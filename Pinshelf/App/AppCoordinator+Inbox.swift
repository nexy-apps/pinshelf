import AppKit
import os
import PinshelfCore

/// メニューバーのアイコン・クリップボード・サービスのメニューから棚に入れる（入れ先は設定で選ぶ）
extension AppCoordinator {
    fileprivate static let servicesLogger = Logger(pinshelf: "services")

    // MARK: - メニューバーのアイコンへのドロップ

    /// メニューバーのアイコンに重ねている間の操作（棚から運んできたものは移動、⌥ でコピー）
    func menuBarDropOperation() -> NSDragOperation {
        guard let drag = InternalShelfDrag.current else { return .copy }
        // 画面端の棚から運んできたものを、画面端の棚に入れ直すことはしない
        if inboxDestination == .edgeShelf, drag.source === edgeDriver.shelf?.model {
            return []
        }
        return InternalShelfDrag.isCopyRequested ? .copy : .move
    }

    /// メニューバーのアイコンに落とされた
    /// - Parameter iconFrame: アイコンの枠（新しい棚を、その下に開く）
    func handleMenuBarDrop(_ pasteboard: NSPasteboard, below iconFrame: CGRect) -> Bool {
        let destination = inboxDestination
        let internalDrag = InternalShelfDrag.current
        let contents = internalDrag == nil ? PasteboardReader.contents(from: pasteboard) : []
        guard internalDrag != nil || !contents.isEmpty else { return false }

        // 画面端の棚から運んできたものを、画面端の棚に入れ直すことはしない
        if destination == .edgeShelf, let source = internalDrag?.source, source === edgeDriver.shelf?.model { return false }

        guard let internalDrag, let source = internalDrag.source else {
            // 外から運んできたもの
            deliver(contents, below: iconFrame)
            return true
        }
        let targetShelf = openInboxTarget(destination, below: iconFrame)
        let target = targetShelf.model
        // 運んできた棚そのものが入れ先になったとき（画面の端にしまった棚から運んできたときなど）は、何もしない
        if source === target { return false }
        // 棚から運んできたもの: 棚から棚へと同じく、移動（⌥ でコピー）
        internalDrag.deliver(to: target)
        finishInboxDelivery(to: targetShelf)
        return true
    }

    // MARK: - クリップボードから棚へ

    /// クリップボードの中身を棚に入れる（ショートカット・メニューバーから）
    /// - Parameter iconFrame: メニューバーから呼んだときのアイコンの枠（新しい棚をその下に開く）。nil ならカーソルの位置
    func addFromClipboard(below iconFrame: CGRect? = nil) {
        let contents = ClipboardImporter.contents()
        guard !contents.isEmpty else {
            NSSound.beep()
            return
        }
        deliver(contents, below: iconFrame)
    }

    /// メニューバー・クリップボード・サービスのメニューから入れる
    /// - Parameters:
    ///   - iconFrame: メニューバーのアイコンの枠（新しい棚をその下に開く）。nil ならカーソルの位置
    ///   - destination: 入れ先（nil なら設定の入れ先）
    func deliver(_ contents: [ShelfItemContent], below iconFrame: CGRect?, to destination: InboxDestination? = nil) {
        let destination = destination ?? inboxDestination
        let targetShelf = openInboxTarget(destination, below: iconFrame)
        targetShelf.model.accept(contents: contents)
        finishInboxDelivery(to: targetShelf)
    }

    /// サービスのメニューの「Pinshelf の棚に入れる…」: カーソルの位置に棚の一覧のメニューを出し、選んだ棚に入れる
    ///
    /// 棚がまだなければ、メニューは出さずに新しい棚に入れる。選んだ棚は、入ったことが分かるよう出して見せる。
    func deliverChoosingShelf(_ contents: [ShelfItemContent]) {
        Self.servicesLogger.debug("サービスの「棚に入れる…」: \(contents.count, privacy: .public) 個、今ある棚 \(self.shelves.count, privacy: .public) 個")
        let intoNewShelf = { self.deliver(contents, below: nil, to: .newShelf) }
        guard !shelves.isEmpty else {
            intoNewShelf()
            return
        }
        let entries = shelves.map { shelf in
            ShelfPickerMenu.Entry(
                id: shelf.id,
                title: shelf.title,
                color: shelf.state.color,
                count: shelf.model.items.count,
                isHidden: shelf.isHidden
            )
        }
        guard let choice = shelfPicker.popUp(entries, at: NSEvent.mouseLocation) else { return }
        // 「新しい棚に入れる」を選んだ・選んでいる間に棚を閉じたときは、新しい棚に入れる
        guard case .shelf(let id) = choice, let shelf = shelves.first(where: { $0.id == id }) else {
            intoNewShelf()
            return
        }
        shelf.model.accept(contents: contents)
        showShelf(id: id)
    }

    /// 設定のショートカットを登録する（変わっていなければ何もしない）
    func updateClipboardHotKey() {
        let shortcut = ShelfBehaviorSettings(defaults: .standard).clipboardShortcut
        guard shortcut != registeredClipboardShortcut else { return }
        registeredClipboardShortcut = shortcut
        clipboardHotKey = nil
        guard let key = shortcut.carbonKey else { return }
        clipboardHotKey = HotKey(keyCode: key.keyCode, modifiers: key.modifiers) { [weak self] in
            self?.addFromClipboard()
        }
    }

    // MARK: - 入れ先

    /// メニューバー・クリップボードから入れるときの入れ先（設定）
    private var inboxDestination: InboxDestination {
        ShelfBehaviorSettings(defaults: .standard).inboxDestination
    }

    /// 入れ先の棚（新しい棚なら開く。アイコンの枠があればその下、なければカーソルの位置に開く）
    private func openInboxTarget(_ destination: InboxDestination, below iconFrame: CGRect?) -> ShelfController {
        if destination == .edgeShelf {
            if let shelf = edgeDriver.shelfForInbox(near: NSEvent.mouseLocation, settings: TriggerSettings(defaults: .standard)) {
                return shelf
            }
        }
        // 新しい棚に入れる（画面端の棚を出せなかったときも）
        let center = iconFrame.map { CGPoint(x: $0.midX, y: $0.minY - ShelfSizing.remembered(.floating, defaults: .standard).height / 2 - 8) }
            ?? NSEvent.mouseLocation
        return openShelf(centeredAt: center)
    }

    /// 入れたあと（画面の端にしまった棚に入れたら、入ったことが分かるよう少しのあいだ開く）
    private func finishInboxDelivery(to shelf: ShelfController) {
        guard shelf === edgeDriver.shelf || shelf.state.isDocked else { return }
        shelf.show()
        shelf.unfold(waitForEntry: true)
    }
}
