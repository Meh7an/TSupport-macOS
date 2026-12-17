import Cocoa
import TGUIKit
import InputDataUI
import LoomCore
import LoomTelegram
import TelegramContext
import SupportMode

final class ChatSupportTemplatesPanel {
    static let maximumListHeight: CGFloat = 300
    static let searchHeight: CGFloat = 51

    let view: InputContextView
    private let screen: LoomScreenController
    private(set) var mode: String = ""

    var choose: (Int) -> Void = { _ in }
    var search: (String) -> Void = { _ in }
    var dismiss: () -> Void = {}

    init?(context: any AccountContextProtocol) {
        guard let environment = (context as? LoomUIContextProviding)?.loomUI else {
            return nil
        }
        weak var owner: ChatSupportTemplatesPanel?
        let libraries = LoomLibraries([LoomTelegramLibraries.library("supportTemplatesPanel")])
        libraries.implementAction("supportTemplatesPanel.choose") { args, _ in
            guard let index = args.first?.asInt else {
                return
            }
            owner?.choose(index)
        }
        libraries.implementAction("supportTemplatesPanel.search") { args, _ in
            owner?.search(args.first?.asString ?? "")
        }
        libraries.implementAction("supportTemplatesPanel.dismiss") { _, _ in
            owner?.dismiss()
        }
        guard let screen = LoomScreens.make(.bundled(id: "chat.input.templates", bundle: .module), environment: environment, account: context, libraries: libraries) as? LoomScreenController else {
            return nil
        }
        self.screen = screen
        self.view = InputContextView(frame: NSMakeRect(0, 0, 320, 100))
        screen.isEmbeddedPage = true
        _ = screen.view
        screen.loomView?.keepsLayoutOnResize = true
        self.view.loomContent = screen.view
        owner = self
    }

    func update(mode: String, rows: [SupportTemplateRow], width: CGFloat) {
        self.mode = mode
        let values: [Value] = rows.enumerated().map { index, row in
            return .record([
                "id": .string("template.\(index).\(row.hashValue)"),
                "question": .string(row.question),
                "keys": .string(row.keys),
                "value": .string(row.value),
                "questionRtl": .bool(supportTemplatesIsRightToLeft(row.question)),
                "keysRtl": .bool(supportTemplatesIsRightToLeft(row.keys)),
                "valueRtl": .bool(supportTemplatesIsRightToLeft(row.value)),
            ])
        }
        self.view.frame = NSMakeRect(self.view.frame.minX, self.view.frame.minY, width, ChatSupportTemplatesPanel.maximumListHeight + ChatSupportTemplatesPanel.searchHeight)
        self.view.loomContent?.frame = self.view.bounds
        self.screen.handle("update", [.string(mode), .list(values)])
    }

    var height: CGFloat {
        let search = self.mode == "search" ? ChatSupportTemplatesPanel.searchHeight : 0
        return min(self.screen.listHeight, ChatSupportTemplatesPanel.maximumListHeight) + search
    }

    func focusSearch() {
        self.screen.handle("focusSearch")
    }

    func navKey(_ name: String) -> Bool {
        return self.screen.loomView?.handleTaking("navKey", [.string(name)]) ?? false
    }
}
