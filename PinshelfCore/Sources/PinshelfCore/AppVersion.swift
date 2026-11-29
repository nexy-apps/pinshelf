import Foundation

/// アプリの版の見分け方（Pinshot と同じく、1.0.0 より前は β 版。正式版は 1.0.0）。
/// 画面に出す言葉（「（β 版）」）は訳すので、アプリの側で付ける
public enum AppVersion {
    /// β 版か（いちばん上の数が 0）
    public static func isBeta(_ version: String) -> Bool {
        guard let major = version.split(separator: ".").first.flatMap({ Int($0) }) else { return false }
        return major < 1
    }
}
