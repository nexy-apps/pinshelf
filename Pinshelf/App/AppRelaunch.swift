import AppKit
import os

/// Pinshelf を開き直す（設定の「一般」で言語を変えたとき。macOS は起動したときに言語を決めるため）
///
/// 新しい Pinshelf を開いてから、いまの Pinshelf を終了する（終了するときに棚を保存する）。
/// 新しい Pinshelf は、前の Pinshelf が終わるのを待ってから動き始める（保存し終える前の棚を読まないように。
/// ショートカットやメニューバーのアイコンも、2 つが同時に動かないように）。
enum AppRelaunch {
    private static let logger = Logger(pinshelf: "app")

    /// 新しい Pinshelf に、待つ相手（いまの Pinshelf のプロセス番号）を伝える起動の引数
    private static let waitArgument = "--wait-for-pid"

    /// 前の Pinshelf を待つ長さの上限（終了が止まっても、いつまでも動き出さないことがないように）
    private static let waitLimit: Duration = .seconds(10)

    /// 新しい Pinshelf を開いて、いまの Pinshelf を終了する
    @MainActor
    static func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.arguments = [waitArgument, String(ProcessInfo.processInfo.processIdentifier)]
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, error in
            DispatchQueue.main.async {
                if let error {
                    // 開けなかったときは終了しない（棚が消えたように見えないように）
                    logger.error("開き直せませんでした: \(error.localizedDescription, privacy: .public)")
                    NSSound.beep()
                    return
                }
                NSApp.terminate(nil)
            }
        }
    }

    /// 起動の引数から、終了を待つ相手のプロセス番号を取り出す（開き直したときだけ値が入る）
    static var previousInstancePID: pid_t? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: waitArgument),
              index + 1 < arguments.count,
              let pid = pid_t(arguments[index + 1])
        else { return nil }
        return pid
    }

    /// 開き直したときは、前の Pinshelf が終わるまで待つ
    @MainActor
    static func waitForPreviousInstance(pid: pid_t) async {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: waitLimit)
        while let previous = NSRunningApplication(processIdentifier: pid), !previous.isTerminated {
            guard clock.now < deadline else {
                logger.error("前の Pinshelf が終わらないまま、開き直しました")
                return
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }
}
