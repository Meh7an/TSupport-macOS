import Cocoa
import SwiftSignalKit
import TelegramCore
import TelegramContext
import InputDataUI
import LoomCore
import LoomTelegram
import SupportMode

enum SupportUserInfoLoomLibrary {
    static func make(context: any AccountContextProtocol) -> LoomLibraries {
        let libraries = LoomLibraries(LoomTelegramLibraries.declarations)
        let session = SupportUserInfoSession()
        libraries.implementAction("supportUserInfo.load") { [weak context] args, call in
            guard let context, let supportContext = context.account.supportContext, let peerId = self.peerId(args.first) else {
                call.send("loaded", [.bool(false), .bool(false), .string(""), .list([])])
                return
            }
            session.disposable.set((context.engine.peers.refreshSupportUserInfo(peerId: peerId) |> deliverOnMainQueue).start(error: { _ in
                call.send("loaded", [.bool(false), .bool(false), .string(""), .list([])])
            }, completed: {
                let info = supportContext.currentUserInfo(peerId: peerId)
                session.original = info
                call.send("loaded", [.bool(true), .bool(info != nil), .string(info?.text ?? ""), LoomInputRichText.records(info?.entities ?? [])])
            }))
        }
        libraries.implementAction("supportUserInfo.save") { [weak context] args, call in
            guard let context, context.account.supportContext != nil, args.count == 4, let peerId = self.peerId(args[0]) else {
                call.send("saved", [.string("failed")])
                return
            }
            let originalEntities = session.original?.entities ?? []
            let original = supportUserInfoContent(text: session.original?.text ?? "", entities: originalEntities, originalEntities: originalEntities)
            let text = args[1].text
            let current = supportUserInfoContent(text: text, entities: LoomInputRichText.messageEntities(text, args[2]), originalEntities: originalEntities)
            let decision = supportUserInfoSaveDecision(original: original, current: current)
            switch decision {
            case .close:
                call.send("saved", [.string("closed")])
            case .tooLong:
                call.send("saved", [.string("tooLong")])
            case .confirmDelete where !args[3].isTruthy:
                call.send("saved", [.string("confirmDelete")])
            case .confirmDelete, .save:
                session.disposable.set((context.engine.peers.saveSupportUserInfo(peerId: peerId, text: current.text, entities: current.entities) |> deliverOnMainQueue).start(error: { _ in
                    call.send("saved", [.string("failed")])
                }, completed: {
                    call.send("saved", [.string("saved")])
                }))
            }
        }
        libraries.implementAction("supportUserInfo.setTitle") { args, call in
            guard let view = call.origin as? NSView, let screen = LoomScreenController.owner(of: view), screen.screenId == "support.user_info", let title = args.first?.asString else { return }
            screen.titleText = title
            screen.hostModal?.modal?.updateHeader(animated: false)
        }
        return libraries
    }

    private static func peerId(_ value: Value?) -> EnginePeer.Id? {
        guard let value, let id = Int64(value.text) else {
            return nil
        }
        let peerId = EnginePeer.Id(id)
        guard peerId.namespace == Namespaces.Peer.CloudUser else {
            return nil
        }
        return peerId
    }
}

private final class SupportUserInfoSession {
    var original: SupportUserInfo?
    let disposable = MetaDisposable()

    deinit {
        self.disposable.dispose()
    }
}
