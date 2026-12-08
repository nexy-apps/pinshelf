import AppKit
import PinshelfCore

/// メニューバーのアイコン
///
/// - 押すとメニューを出す（新しい棚を開く・画面端の棚を開く・最近閉じた棚・お気に入り・設定・アップデートを確認・終了）
/// - ファイル・テキスト・リンクを落とすと、棚に入れる（入れ先は設定で選ぶ）
/// - 新しい版を見つけたら、アイコンを右下に下向きの矢印の丸が入ったものに替え、メニューのいちばん上で知らせる
///
/// アイコンのウィンドウにドラッグの種類を登録し、そのウィンドウの delegate としてドロップを受け取る
/// （NSWindow は、自分に届いたドラッグをこの delegate に回す）。
final class StatusItemController: NSObject, NSWindowDelegate, NSDraggingDestination, NSMenuDelegate {
    var onNewShelf: (() -> Void)?
    /// お気に入りの棚の一覧（メニューを開くたびに聞く）
    var favoriteShelves: (() -> [FavoriteShelfEntry])?
    /// お気に入りの棚を選んだ
    var onSelectFavoriteShelf: ((UUID) -> Void)?
    /// お気に入りから削除する棚を選んだ
    var onRemoveFavoriteShelf: ((UUID) -> Void)?
    /// 「お気に入り一覧…」を選んだ
    var onOpenFavorites: (() -> Void)?
    /// 「クリップボードから棚へ」を選んだ（アイコンの枠）
    var onAddFromClipboard: ((CGRect) -> Void)?
    /// 最近閉じた棚の一覧（メニューを開くたびに聞く）
    var recentShelves: (() -> [RecentShelfEntry])?
    /// 最近閉じた棚を選んだ
    var onReopenRecentShelf: ((UUID) -> Void)?
    /// 最近閉じた棚の履歴を消す
    var onClearRecentShelves: (() -> Void)?
    var onOpenEdgeShelf: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    /// 「不具合の報告・改善の依頼…」を選んだ。nil のとき（中継の URL のないビルド）は、メニューに出さない
    var onReportFeedback: (() -> Void)?
    /// 重ねている間に見せる操作（コピー・移動）
    var dropOperation: (() -> NSDragOperation)?
    /// 落とされた（ペーストボード・アイコンの枠）。受け取ったら true を返す
    var onDrop: ((NSPasteboard, CGRect) -> Bool)?

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    /// 更新の状態（新しい版の知らせ・「アップデートを確認…」）
    private let updates: AppUpdates
    /// ふだんのアイコン
    private let normalIcon = AppIcon.symbol(accessibilityDescription: "Pinshelf")
    /// 新しい版があるときのアイコン（右下に下向きの矢印の丸）
    private let updateIcon = AppIcon.symbolWithUpdateBadge(accessibilityDescription: String(localized: "Pinshelf（新しいバージョンがあります）"))
    private var windowObservation: NSKeyValueObservation?

    private static let toolTip = String(localized: "Pinshelf（ここにドロップすると棚に入れます）")
    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    init(updates: AppUpdates) {
        self.updates = updates
        super.init()
        if let button = statusItem.button {
            // アプリのアイコンと同じ絵の、1 色の印（テンプレート画像）
            button.image = normalIcon
            button.toolTip = Self.toolTip
        }
        updates.onPendingVersionChange = { [weak self] version in
            self?.showPendingUpdate(version)
        }
        showPendingUpdate(updates.pendingVersion)
        let menu = NSMenu()
        menu.delegate = self
        // 「クリップボードから棚へ」は、クリップボードの中身があるときだけ選べるようにする
        menu.autoenablesItems = false
        statusItem.menu = menu
        registerForDrops()
    }

    // MARK: - メニュー

    /// メニューを開くたびに作り直す（お気に入りの棚の一覧が変わるため）
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        // 自動で見つけた新しい版は、いちばん上で知らせる（選ぶと、更新の画面が出る）
        if let version = updates.pendingVersion {
            let update = item("新しいバージョン \(version) があります…", action: #selector(checkForUpdates))
            update.image = NSImage(systemSymbolName: "arrow.down.circle.fill", accessibilityDescription: nil)
            menu.addItem(update)
            menu.addItem(.separator())
        }
        menu.addItem(item("新しい棚を開く", action: #selector(newShelf)))
        menu.addItem(item("画面の端の棚を開く", action: #selector(openEdgeShelf)))
        let paste = item("クリップボードから棚へ", action: #selector(addFromClipboard))
        let shortcut = ShelfBehaviorSettings(defaults: .standard).clipboardShortcut
        if shortcut != .off {
            paste.keyEquivalent = "v"
            paste.keyEquivalentModifierMask = shortcut.menuModifiers
        }
        paste.isEnabled = ClipboardImporter.hasContents()
        menu.addItem(paste)
        menu.addItem(makeRecentShelvesItem())
        menu.addItem(item("お気に入り一覧…", action: #selector(openFavorites)))

        let favorites = favoriteShelves?() ?? []
        if !favorites.isEmpty {
            menu.addItem(.separator())
            menu.addItem(.sectionHeader(title: String(localized: "お気に入りの棚")))
            for entry in favorites {
                let shelfItem = self.shelfItem(entry.title, color: entry.color, id: entry.id, action: #selector(selectFavoriteShelf(_:)))
                // 名前の下に、件数と棚のメモを小さく出す
                let count = String(localized: "\(entry.count) 個")
                shelfItem.subtitle = entry.note.map { String(localized: "\(count)・\($0)") } ?? count
                shelfItem.state = entry.isVisible ? .on : .off
                shelfItem.toolTip = entry.isVisible ? String(localized: "出している棚を前に出します") : String(localized: "閉じている棚を出します")
                menu.addItem(shelfItem)
            }
            menu.addItem(makeRemoveFavoritesItem(favorites))
        }

        menu.addItem(.separator())
        menu.addItem(item("設定…", action: #selector(openSettings), key: ","))
        // 更新の機能を使えるビルドだけ（公開鍵の入っていないビルドでは出さない）
        if updates.isAvailable {
            let check = item("アップデートを確認…", action: #selector(checkForUpdates))
            // 裏で確かめている途中・ダウンロードの途中は選べない
            check.isEnabled = updates.canCheck
            menu.addItem(check)
        }
        // 不具合の報告・改善の依頼（中継の URL の入ったビルドだけ）
        if onReportFeedback != nil {
            menu.addItem(item("不具合の報告・改善の依頼…", action: #selector(reportFeedback)))
        }
        menu.addItem(.separator())
        let quit = NSMenuItem(title: String(localized: "Pinshelf を終了"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    /// メニューの項目（文字は、いまの言語に訳して出す）
    private func item(_ title: LocalizedStringResource, action: Selector, key: String = "") -> NSMenuItem {
        item(verbatim: String(localized: title), action: action, key: key)
    }

    /// メニューの項目（文字は訳さず、そのまま出す。棚の名前など）
    private func item(verbatim title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    /// 棚 1 つの項目（色の丸と名前。選んだときに、どの棚かが分かるよう棚の ID を持たせる）
    private func shelfItem(_ title: String, color: ShelfColor, id: UUID, action: Selector) -> NSMenuItem {
        let item = item(verbatim: title, action: action)
        item.image = color.menuImage
        item.representedObject = id
        return item
    }

    /// 選んだ棚の項目の、棚の ID
    private static func shelfID(of item: NSMenuItem) -> UUID? {
        item.representedObject as? UUID
    }

    @objc private func newShelf() { onNewShelf?() }
    @objc private func openEdgeShelf() { onOpenEdgeShelf?() }
    @objc private func openSettings() { onOpenSettings?() }
    @objc private func addFromClipboard() { onAddFromClipboard?(iconFrame) }
    @objc private func checkForUpdates() { updates.check() }
    @objc private func reportFeedback() { onReportFeedback?() }

    // MARK: - 新しい版の知らせ

    /// 知らせる新しい版があれば、矢印の入ったアイコンに替え、なければふだんのアイコンに戻す
    private func showPendingUpdate(_ version: String?) {
        statusItem.button?.image = version == nil ? normalIcon : updateIcon
        statusItem.button?.toolTip = version.map { String(localized: "Pinshelf（新しいバージョン \($0) があります）") } ?? Self.toolTip
    }

    /// 「最近閉じた棚 ▸」（閉じた棚がなければ選べない）
    private func makeRecentShelvesItem() -> NSMenuItem {
        let recent = recentShelves?() ?? []
        let parent = NSMenuItem(title: String(localized: "最近閉じた棚"), action: nil, keyEquivalent: "")
        parent.isEnabled = !recent.isEmpty
        guard !recent.isEmpty else { return parent }

        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for entry in recent {
            let shelfItem = self.shelfItem(entry.title, color: entry.color, id: entry.id, action: #selector(reopenRecentShelf(_:)))
            // 件数（英語では単数・複数を分ける）と、閉じてからの時間を並べる
            let count = String(localized: "\(entry.count) 個")
            let closed = Self.relativeDateFormatter.localizedString(for: entry.closedAt, relativeTo: .now)
            shelfItem.subtitle = String(localized: "\(count)・\(closed)")
            shelfItem.toolTip = String(localized: "閉じたときの位置に、中身ごと開き直します")
            submenu.addItem(shelfItem)
        }
        submenu.addItem(.separator())
        submenu.addItem(item("履歴を消す", action: #selector(clearRecentShelves)))
        parent.submenu = submenu
        return parent
    }

    @objc private func reopenRecentShelf(_ sender: NSMenuItem) {
        if let id = Self.shelfID(of: sender) {
            onReopenRecentShelf?(id)
        }
    }

    @objc private func clearRecentShelves() { onClearRecentShelves?() }

    @objc private func selectFavoriteShelf(_ sender: NSMenuItem) {
        if let id = Self.shelfID(of: sender) {
            onSelectFavoriteShelf?(id)
        }
    }

    @objc private func openFavorites() { onOpenFavorites?() }

    /// 「お気に入りから外す ▸」。外す棚を、この中から選ぶ
    private func makeRemoveFavoritesItem(_ favorites: [FavoriteShelfEntry]) -> NSMenuItem {
        let parent = NSMenuItem(title: String(localized: "お気に入りから外す"), action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        submenu.autoenablesItems = false
        for entry in favorites {
            let removeItem = shelfItem(entry.title, color: entry.color, id: entry.id, action: #selector(removeFavoriteShelf(_:)))
            removeItem.toolTip = entry.isVisible
                ? String(localized: "お気に入りから外します（棚は、ふつうの棚として残ります）")
                : String(localized: "お気に入りから外して閉じます（「最近閉じた棚」から開き直せます）")
            submenu.addItem(removeItem)
        }
        parent.submenu = submenu
        return parent
    }

    @objc private func removeFavoriteShelf(_ sender: NSMenuItem) {
        if let id = Self.shelfID(of: sender) {
            onRemoveFavoriteShelf?(id)
        }
    }

    // MARK: - ドロップ

    private func registerForDrops() {
        guard let button = statusItem.button else { return }
        if let window = button.window {
            attachDropTarget(to: window)
            return
        }
        // まだアイコンのウィンドウができていなければ、作られるのを待つ
        windowObservation = button.observe(\.window, options: [.new]) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self, let window = self.statusItem.button?.window else { return }
                self.windowObservation?.invalidate()
                self.windowObservation = nil
                self.attachDropTarget(to: window)
            }
        }
    }

    private func attachDropTarget(to window: NSWindow) {
        window.registerForDraggedTypes([.fileURL, .URL, .string])
        window.delegate = self
    }

    /// アイコンの枠（画面座標）
    private var iconFrame: CGRect {
        statusItem.button?.window?.frame ?? .zero
    }

    func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        let operation = dropOperation?() ?? .copy
        statusItem.button?.highlight(!operation.isEmpty)
        return operation
    }

    func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        // ⌥ を押した・離したときに、コピーと移動を切り替える
        dropOperation?() ?? .copy
    }

    func draggingExited(_ sender: (any NSDraggingInfo)?) {
        statusItem.button?.highlight(false)
    }

    func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        statusItem.button?.highlight(false)
        return onDrop?(sender.draggingPasteboard, iconFrame) ?? false
    }
}
