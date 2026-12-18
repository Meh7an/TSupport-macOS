import Cocoa
import TGUIKit
import KeyboardKey
import TelegramCore
import TelegramContext
import InputDataUI
import LoomCore
import RichTextEditorViews
import SupportMode

@available(macOS 12, *)
func supportRichTextEditorTemplates(chatInteraction: ChatInteraction, isEditing: Bool) -> RichTextEditorSupportTemplates? {
    guard let input = chatInteraction.makeSupportTemplatesInput?() else {
        return nil
    }
    return RichTextEditorSupportTemplates(input: input, chatInteraction: chatInteraction, isEditing: isEditing)
}

@available(macOS 12, *)
final class RichTextEditorSupportTemplates {
    static let panelInset: CGFloat = 16
    static let panelTop: CGFloat = 63

    let input: SupportTemplatesInput
    private let context: any AccountContextProtocol
    private let chatInteraction: ChatInteraction
    private let isEditing: Bool
    private weak var session: EditorSession?
    private weak var screen: LoomScreenController?
    private var panel: ChatSupportTemplatesPanel?
    private let tabOwner = SupportTemplatesHandlerOwner()
    private let panelOwner = SupportTemplatesHandlerOwner()

    init(input: SupportTemplatesInput, chatInteraction: ChatInteraction, isEditing: Bool) {
        self.input = input
        self.context = chatInteraction.interactionContext
        self.chatInteraction = chatInteraction
        self.isEditing = isEditing
    }

    func attach(session: EditorSession, screen: LoomScreenController) {
        self.session = session
        self.screen = screen
        let editor = session.editor
        let isEditing = self.isEditing
        let chatInteraction = self.chatInteraction
        let contact = supportTemplatesContactHost(chatInteraction: chatInteraction, isEditing: { [weak chatInteraction] in
            return isEditing || chatInteraction?.presentation.interfaceState.editState != nil
        }, send: { [weak self] contact, switches in
            self?.sendContact(contact, switches: switches)
        })
        self.input.target = { [weak editor] in
            return editor.map { supportTemplatesEditorTarget($0, contact: contact) }
        }
        self.input.display = { [weak self] content in
            self?.show(content)
        }
        self.input.stateChanged = { [weak screen] isAvailable, isOpen in
            screen?.set("supportTemplates", .bool(isAvailable))
            screen?.set("templatesActive", .bool(isOpen))
        }
        editor.onTextOrSelectionChange = { [weak self] in
            self?.input.textChanged()
        }
    }

    func appeared() {
        let window = self.context.window
        window.set(handler: { [weak self] event -> KeyHandlerResult in
            guard let self, let editor = self.session?.editor, editor.window?.firstResponder === editor.inputResponder, !editor.isCaretInTable else {
                return .rejected
            }
            return self.input.tab(backward: event.modifierFlags.contains(.shift)) ? .invoked : .rejected
        }, with: self.tabOwner, for: .Tab, priority: .modal)
    }

    func buttonPressed() {
        self.input.buttonPressed()
    }

    func closed() {
        self.input.close(refocus: false)
        self.context.window.removeAllHandlers(for: self.tabOwner)
        self.hidePanel()
    }

    private func sendContact(_ contact: TelegramMediaContact, switches: Bool) {
        guard let session = self.session, let screen = self.screen else {
            return
        }
        let chatInteraction = self.chatInteraction
        let (id, kind) = session.prepareSendWithSupportContact(after: { [weak chatInteraction] in
            chatInteraction?.supportSendContact?(contact, switches)
        })
        _ = screen.handle("sendReady", [.int(id), .string(kind)])
    }

    private func makePanel() -> ChatSupportTemplatesPanel? {
        if let panel = self.panel {
            return panel
        }
        guard let panel = ChatSupportTemplatesPanel(context: self.context) else {
            return nil
        }
        panel.choose = { [weak self] index in
            self?.input.choose(index: index)
        }
        panel.search = { [weak self] query in
            self?.input.searchChanged(query)
        }
        panel.dismiss = { [weak self] in
            self?.input.dismiss()
        }
        self.panel = panel
        return panel
    }

    private func panelFrame(in host: NSView, height: CGFloat) -> NSRect {
        let width = max(0, host.bounds.width - RichTextEditorSupportTemplates.panelInset * 2)
        let top = RichTextEditorSupportTemplates.panelTop
        let y = host.isFlipped ? top : host.bounds.height - top - height
        return NSMakeRect(RichTextEditorSupportTemplates.panelInset, y, width, height)
    }

    private func show(_ content: SupportTemplatesPanelContent?) {
        guard let content else {
            self.hidePanel()
            return
        }
        guard let host = self.screen?.view, let panel = self.makePanel() else {
            return
        }
        let wasShown = panel.view.superview != nil
        let wasSearch = panel.mode == SupportTemplatesPanelContent.Mode.search.rawValue
        panel.update(mode: content.mode.rawValue, rows: content.rows, width: self.panelFrame(in: host, height: 0).width)
        panel.view.frame = self.panelFrame(in: host, height: panel.height)
        if !wasShown {
            host.addSubview(panel.view)
            self.installPanelHandlers()
        }
        panel.view.loomContent?.frame = panel.view.bounds
        if content.mode == .search && (!wasShown || !wasSearch) {
            panel.focusSearch()
        }
    }

    private func hidePanel() {
        guard let panel = self.panel, panel.view.superview != nil else {
            return
        }
        self.context.window.removeAllHandlers(for: self.panelOwner)
        panel.view.removeFromSuperview()
    }

    private func installPanelHandlers() {
        let window = self.context.window
        let keys: [(KeyboardKey, String)] = [(.DownArrow, "down"), (.UpArrow, "up"), (.Return, "return"), (.Escape, "escape"), (.Tab, "tab")]
        for (key, name) in keys {
            window.set(handler: { [weak self] event -> KeyHandlerResult in
                guard let self, let panel = self.panel, panel.view.superview != nil else {
                    return .rejected
                }
                if name == "tab" && event.modifierFlags.contains(.shift) {
                    return .rejected
                }
                if panel.navKey(name) {
                    return .invoked
                }
                return name == "up" || name == "down" ? .invokeNext : .rejected
            }, with: self.panelOwner, for: key, priority: .supreme)
        }
        window.set(mouseHandler: { [weak self] event -> KeyHandlerResult in
            guard let self, let panel = self.panel, panel.view.superview != nil, self.input.isSearching else {
                return .rejected
            }
            let point = panel.view.convert(event.locationInWindow, from: nil)
            if !NSPointInRect(point, panel.view.bounds) {
                self.input.close(refocus: false)
            }
            return .rejected
        }, with: self.panelOwner, for: .leftMouseDown, priority: .supreme)
    }
}
