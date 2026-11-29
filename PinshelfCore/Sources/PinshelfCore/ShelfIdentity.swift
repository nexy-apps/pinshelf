import Foundation

/// 棚の色（Finder のタグと同じ並び）
public enum ShelfColor: String, CaseIterable, Codable, Sendable {
    case none
    case red
    case orange
    case yellow
    case green
    case blue
    case purple
    case gray
}

/// 棚の名前
public enum ShelfNaming {
    /// 仮の名前の頭。言語によらない記号にする（訳さない。Pin シリーズの決まり 16 の節）
    public static let defaultPrefix = "#"

    /// 前の版が付けていた仮の名前の頭（「棚 1」）。付いている名前はそのまま残すので、番号を数えるときに使う
    static let legacyPrefix = "棚 "

    /// 名前のない棚をお気に入りにしたときに付ける、仮の名前（「#1」「#2」…。使っていない番号のうち、いちばん小さいもの。
    /// 前の版の「棚 3」も、使っている番号として数える）
    public static func defaultName(existing names: [String]) -> String {
        let used = Set(names.compactMap(number(in:)))
        var number = 1
        while used.contains(number) {
            number += 1
        }
        return "\(defaultPrefix)\(number)"
    }

    /// 入力された名前を整える（前後の空白を除き、空なら名前なし）
    public static func normalized(_ name: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// 「#3」（前の版の「棚 3」）のような仮の名前の番号
    private static func number(in name: String) -> Int? {
        for prefix in [defaultPrefix, legacyPrefix] where name.hasPrefix(prefix) {
            let digits = name.dropFirst(prefix.count)
            // 「# 3」「#+3」のような名前は数えない（Int は頭の空白は断るが、「+」は受け付けるため、数字だけかを見る）
            guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
            return Int(digits)
        }
        return nil
    }
}
