import Cocoa
import SwiftSignalKit
import TelegramCore
import TelegramContext
import SupportMode

struct SupportTemplatesContactHost {
    let isEditing: () -> Bool
    let canSendWithoutSwitching: () -> Bool
    let checkSend: (TelegramMediaContact) -> Bool
    let notice: (String) -> Void
    let confirm: (_ template: SupportContactTemplate, _ canSendWithoutSwitching: Bool, _ completion: @escaping (SupportContactTemplateAction?) -> Void) -> Void
    let send: (_ contact: TelegramMediaContact, _ switches: Bool) -> Void
}

struct SupportTemplatesInputTarget {
    let caretText: () -> (text: String, selection: NSRange)?
    let replace: (_ range: NSRange?, _ value: String) -> Void
    let focus: () -> Void
    let contact: SupportTemplatesContactHost?
}

struct SupportTemplatesPanelContent: Equatable {
    enum Mode: String {
        case search
        case slash
    }

    let mode: Mode
    let rows: [SupportTemplateRow]
}

final class SupportTemplatesInput {
    private enum Mode: Equatable {
        case closed
        case search(String)
        case slash(NSRange, [SupportTemplateRow])
    }

    private var composer: SupportTemplatesComposer? {
        didSet {
            self.notifyState()
        }
    }
    private var autocomplete = true
    private var mode: Mode = .closed {
        didSet {
            self.notifyState()
        }
    }
    private var lastState: (isAvailable: Bool, isOpen: Bool)?
    private var dismissedSlashText: String?
    private var shownRows: [SupportTemplateRow] = []
    private let disposable = DisposableSet()

    var target: () -> SupportTemplatesInputTarget? = { nil }
    var display: (SupportTemplatesPanelContent?) -> Void = { _ in }
    var stateChanged: (_ isAvailable: Bool, _ isOpen: Bool) -> Void = { _, _ in } {
        didSet {
            self.lastState = nil
            self.notifyState()
        }
    }

    init(context: any AccountContextProtocol) {
        let library = SupportTemplatesLibraries.library(accountBasePath: context.account.basePath)
        self.composer = library?.makeComposer()
        if let library {
            self.disposable.add((library.state |> deliverOnMainQueue).start(next: { [weak self, weak library] _ in
                if let library {
                    self?.updateTemplates(library)
                }
            }))
        }
        let autocomplete = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.ApplicationSpecificPreference(key: PreferencesKeys.supportSettings))
        |> map { entry -> Bool in
            return (entry?.get(SupportSettings.self) ?? .default).templatesAutocomplete
        }
        |> distinctUntilChanged
        |> deliverOnMainQueue
        self.disposable.add(autocomplete.start(next: { [weak self] value in
            self?.autocomplete = value
        }))
    }

    deinit {
        self.disposable.dispose()
    }

    var isOpen: Bool {
        return self.mode != .closed
    }

    var isSearching: Bool {
        if case .search = self.mode {
            return true
        }
        return false
    }

    private func notifyState() {
        let state = (isAvailable: self.composer?.isAvailable ?? false, isOpen: self.mode != .closed)
        if let lastState = self.lastState, lastState == state {
            return
        }
        self.lastState = state
        self.stateChanged(state.isAvailable, state.isOpen)
    }

    func buttonPressed() {
        guard let composer = self.composer, let target = self.target() else {
            return
        }
        let current = target.caretText()
        let action = composer.buttonAction(text: current?.text ?? "", selection: current?.selection ?? NSRange(location: 0, length: 0), autocomplete: self.autocomplete, panelIsOpen: self.isOpen)
        self.perform(action, hasCaretText: current != nil)
    }

    private func updateTemplates(_ library: SupportTemplatesLibrary) {
        if let composer = self.composer, composer.isBuilt(from: library) {
            return
        }
        let composer = library.makeComposer()
        if self.composer == nil && composer == nil {
            return
        }
        self.composer = composer
        switch self.mode {
        case .closed:
            break
        case .search:
            self.show()
        case .slash:
            self.mode = .closed
            self.textChanged()
            if self.mode == .closed {
                self.display(nil)
            }
        }
    }

    func tab(backward: Bool) -> Bool {
        guard let composer = self.composer, let target = self.target() else {
            return false
        }
        let current = target.caretText()
        let action = composer.tabAction(text: current?.text ?? "", selection: current?.selection ?? NSRange(location: 0, length: 0), autocomplete: self.autocomplete, panelIsOpen: self.isSearching, backward: backward)
        if action == .pass {
            return false
        }
        self.perform(action, hasCaretText: current != nil)
        return true
    }

    private func perform(_ action: SupportTemplatesTabAction, hasCaretText: Bool) {
        switch action {
        case .pass, .swallow:
            break
        case .close:
            self.close(refocus: true)
        case .open:
            self.mode = .search("")
            self.show()
        case let .expand(replacement):
            if hasCaretText {
                self.insert(value: replacement.value, range: replacement.range)
            }
        }
    }

    func textChanged() {
        if self.isSearching {
            return
        }
        let wasSlash = self.mode != .closed
        let current = self.target()?.caretText() ?? (text: "", selection: NSRange(location: 0, length: 0))
        if let dismissed = self.dismissedSlashText {
            if dismissed == current.text {
                return
            }
            self.dismissedSlashText = nil
        }
        if let slash = self.composer?.slash(text: current.text, selection: current.selection) {
            let mode = Mode.slash(slash.range, slash.rows)
            if mode != self.mode {
                self.mode = mode
                self.show()
            }
        } else if wasSlash {
            self.mode = .closed
            self.display(nil)
        }
    }

    func searchChanged(_ query: String) {
        guard self.isSearching else {
            return
        }
        self.mode = .search(query)
        self.show()
    }

    func dismiss() {
        if case .slash = self.mode {
            self.dismissedSlashText = self.target()?.caretText()?.text
        }
        self.close(refocus: true)
    }

    func close(refocus: Bool) {
        guard self.mode != .closed else {
            return
        }
        self.mode = .closed
        self.display(nil)
        if refocus {
            self.target()?.focus()
        }
    }

    func choose(index: Int) {
        guard index >= 0, index < self.shownRows.count else {
            return
        }
        let row = self.shownRows[index]
        var range: NSRange?
        if case let .slash(slashRange, _) = self.mode {
            range = slashRange
        }
        if row.isContact {
            self.contactChosen(row.value, replacing: range)
            return
        }
        self.insert(value: row.value, range: range)
    }

    private func contactChosen(_ value: String, replacing range: NSRange?) {
        guard let target = self.target(), let host = target.contact else {
            self.close(refocus: true)
            return
        }
        let current = target.caretText()
        let choice = supportContactTemplateChoice(value: value, isEditing: host.isEditing(), composerText: current?.text ?? "", selection: current?.selection ?? NSRange(location: 0, length: 0), replacing: range)
        switch choice {
        case .malformed:
            host.notice(L.support.contactTemplatesMalformed)
        case .finishEditing:
            host.notice(L.support.contactTemplatesFinishEditing)
        case let .confirm(template):
            let contact = TelegramMediaContact(firstName: template.firstName, lastName: template.lastName, phoneNumber: template.phone, peerId: nil, vCardData: nil)
            guard host.checkSend(contact) else {
                self.close(refocus: true)
                return
            }
            self.close(refocus: false)
            host.confirm(template, host.canSendWithoutSwitching(), { [weak self] action in
                self?.contactResolved(action, comment: template.comment, contact: contact, replacing: range)
            })
        }
    }

    private func contactResolved(_ action: SupportContactTemplateAction?, comment: String, contact: TelegramMediaContact, replacing range: NSRange?) {
        guard let target = self.target() else {
            return
        }
        target.focus()
        guard let action else {
            return
        }
        target.replace(range, comment)
        target.contact?.send(contact, action == .send)
    }

    private func insert(value: String, range: NSRange?) {
        guard let target = self.target() else {
            return
        }
        if supportTemplatesValueIsContact(value) {
            self.contactChosen(value, replacing: range)
            return
        }
        self.close(refocus: true)
        target.focus()
        target.replace(range, value)
    }

    private func show() {
        guard let composer = self.composer else {
            self.mode = .closed
            self.display(nil)
            return
        }
        switch self.mode {
        case .closed:
            self.shownRows = []
            self.display(nil)
        case let .search(query):
            self.shownRows = composer.search(query)
            self.display(SupportTemplatesPanelContent(mode: .search, rows: self.shownRows))
        case let .slash(_, rows):
            self.shownRows = rows
            self.display(SupportTemplatesPanelContent(mode: .slash, rows: rows))
        }
    }
}
