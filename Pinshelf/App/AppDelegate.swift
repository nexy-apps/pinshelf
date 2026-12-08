import AppKit
import os
import PinshelfCore

/// アプリの入口
///
/// メニューバーに常駐し、ふだんは Dock には出さない（Info.plist の LSUIElement。設定・お気に入り一覧を開いている間だけ出す。DockIcon）。
/// メニューバーのアイコンにドロップを受けるため、SwiftUI の MenuBarExtra ではなく AppKit の NSStatusItem を使う。
@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let logger = Logger(pinshelf: "app")

    private let coordinator = AppCoordinator()
    private let launchAtLogin = LaunchAtLogin()
    /// 更新の状態（メニューバーのメニューと、設定の「一般」に出す）
    private let updates = AppUpdates(defaults: .standard, currentBuild: Bundle.main.buildNumber)
    /// 更新の仕組み（公開鍵の入っていないビルドでは nil。SparkleUpdater）
    private var updater: SparkleUpdater?
    private lazy var settingsWindow = SettingsWindowController(launchAtLogin: launchAtLogin, updates: updates)
    private lazy var favoritesWindow = FavoritesWindowController(list: coordinator.favoritesList)
    private var statusItem: StatusItemController?
    /// サービスのメニュー（右クリック →「サービス」）から棚に入れる受け口
    private lazy var serviceProvider = ServiceProvider(coordinator: coordinator)
    private lazy var mainMenu = MainMenu(openSettings: { [weak self] in self?.openSettings() })
    /// 終了の合図（killall など）を受けて、ふつうに終了する（棚を保存してから止まる）
    private var terminateSignal: (any DispatchSourceSignal)?
    /// 棚などを動かし始めたか（開き直したときは、前の Pinshelf を待ってから動き始める）
    private var isStarted = false

    static func main() {
        // 画面の言葉を読む前に、画面の言語を決める
        InterfaceLanguage.apply()
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    /// Dock のアイコンを押したとき（設定・お気に入り一覧を開いている間だけ Dock に出る）。開いているウィンドウを前に出す
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        DockIcon.bringWindowsToFront()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 確認の画面などに出すアイコンを、作ったアイコンにする（Dock に出すときは、DockIcon がもう一度設定する）
        AppIcon.applyToApp()
        mainMenu.install()
        handleTerminateSignal()
        // 言語を変えて開き直したときだけ、前の Pinshelf が棚を保存して終わるのを待ってから動き始める。
        // ふつうの起動ではその場で始め、サービスのメニューの受け口も起動直後から使えるようにする
        if let pid = AppRelaunch.previousInstancePID {
            Task {
                await AppRelaunch.waitForPreviousInstance(pid: pid)
                self.start()
            }
        } else {
            start()
        }
    }

    /// 棚・メニューバーのアイコン・更新の仕組みを動かし始める
    private func start() {
        isStarted = true
        coordinator.openSettings = { [weak self] in self?.openSettings() }
        coordinator.start()
        serviceProvider.register()
        updater = SparkleUpdater.start(updates: updates)
        logLaunch()

        let statusItem = StatusItemController(updates: updates)
        statusItem.onNewShelf = { [weak self] in self?.coordinator.openShelfFromMenu() }
        statusItem.onOpenEdgeShelf = { [weak self] in self?.coordinator.openEdgeShelf() }
        statusItem.onOpenSettings = { [weak self] in self?.openSettings() }
        if FeedbackReporter.endpoint != nil {
            statusItem.onReportFeedback = { [weak self] in
                FeedbackReporter.show(shelves: self?.coordinator.shelves ?? [])
            }
        }
        statusItem.favoriteShelves = { [weak self] in self?.coordinator.favoriteShelfEntries() ?? [] }
        statusItem.onSelectFavoriteShelf = { [weak self] id in self?.coordinator.showShelf(id: id) }
        statusItem.onRemoveFavoriteShelf = { [weak self] id in self?.coordinator.removeFavorite(id: id) }
        statusItem.onOpenFavorites = { [weak self] in self?.favoritesWindow.show() }
        statusItem.onAddFromClipboard = { [weak self] iconFrame in self?.coordinator.addFromClipboard(below: iconFrame) }
        statusItem.recentShelves = { [weak self] in self?.coordinator.recentShelfEntries() ?? [] }
        statusItem.onReopenRecentShelf = { [weak self] id in self?.coordinator.reopenRecentShelf(id: id) }
        statusItem.onClearRecentShelves = { [weak self] in self?.coordinator.clearRecentShelves() }
        statusItem.dropOperation = { [weak self] in self?.coordinator.menuBarDropOperation() ?? [] }
        statusItem.onDrop = { [weak self] pasteboard, iconFrame in
            self?.coordinator.handleMenuBarDrop(pasteboard, below: iconFrame) ?? false
        }
        self.statusItem = statusItem
    }

    /// 起動したことを記録に残す（更新のあと、どの版が動いているか、「ログイン時に起動」が入ったままかを、あとから確かめられるように）
    private func logLaunch() {
        let version = Bundle.main.shortVersion ?? "?"
        let build = Bundle.main.buildNumber ?? "?"
        let loginItem = String(describing: launchAtLogin.status)
        Self.logger.notice("起動しました: 版 \(version, privacy: .public)（ビルド \(build, privacy: .public)）、ログイン時に起動: \(loginItem, privacy: .public)")
    }

    /// 設定のウィンドウを開く（メニューバーのアイコン・上のメニューバー・棚のメニューから）
    private func openSettings() {
        settingsWindow.show()
    }

    /// 終了するとき（メニューの終了・ログアウト・make stop など）、棚を保存する
    func applicationWillTerminate(_ notification: Notification) {
        // 動き始める前（前の Pinshelf を待っている間）に終わるときは、保存しない（読み込む前の空の棚で上書きしないように）
        guard isStarted else { return }
        coordinator.stop()
    }

    /// killall（make run・make stop）で送られる終了の合図でも、すぐには止まらず、ふつうに終了する
    private func handleTerminateSignal() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler {
            MainActor.assumeIsolated {
                NSApp.terminate(nil)
            }
        }
        source.resume()
        terminateSignal = source
    }
}
