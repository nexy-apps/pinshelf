import Foundation

/// 棚の期限の長さ（棚の … メニューの「期限」で選ぶ）
public enum ShelfExpiryOption: String, CaseIterable, Codable, Sendable {
    /// 今日だけ（次の 0 時まで）
    case today
    /// 3 日
    case threeDays
    /// 1 週間
    case oneWeek

    /// 日数
    private var days: Int {
        switch self {
        case .today: 1
        case .threeDays: 3
        case .oneWeek: 7
        }
    }

    /// 選んだときからの期限の時刻（「今日だけ」は、次の日の 0 時）
    public func deadline(from date: Date, calendar: Calendar = .current) -> Date {
        let base = self == .today ? calendar.startOfDay(for: date) : date
        return calendar.date(byAdding: .day, value: days, to: base) ?? base.addingTimeInterval(Double(days) * 24 * 60 * 60)
    }
}

/// 棚の期限（期限が来たら、ロックしていないものを棚から外す。1 回きりで、外したら期限はなくなる）
public struct ShelfExpiry: Codable, Equatable, Sendable {
    /// 選んだ長さ（メニューの印に使う）
    public var option: ShelfExpiryOption
    /// 期限の時刻
    public var expiresAt: Date

    public init(option: ShelfExpiryOption, expiresAt: Date) {
        self.option = option
        self.expiresAt = expiresAt
    }

    /// その長さで、今から期限を決める
    public init(option: ShelfExpiryOption, from date: Date = .now, calendar: Calendar = .current) {
        self.init(option: option, expiresAt: option.deadline(from: date, calendar: calendar))
    }

    /// 期限が来たか
    public func isExpired(at date: Date = .now) -> Bool {
        date >= expiresAt
    }

    /// 残りの時間を、見出しに出す単位で（いちばん大きい単位だけ。切り上げる）
    public func remaining(at date: Date = .now) -> Remaining {
        let seconds = expiresAt.timeIntervalSince(date)
        guard seconds > 0 else { return .expired }
        let minutes = Int((seconds / 60).rounded(.up))
        if minutes < 60 { return .minutes(minutes) }
        let hours = Int((seconds / 3600).rounded(.up))
        if hours < 48 { return .hours(hours) }
        return .days(Int((seconds / 86400).rounded(.up)))
    }

    /// 残りの時間
    public enum Remaining: Equatable, Sendable {
        case expired
        case minutes(Int)
        case hours(Int)
        case days(Int)
    }
}

extension Shelf {
    /// 期限が来たときに外すもの（ロックしたものは残す）
    public var idsRemovedOnExpiry: Set<ShelfItem.ID> {
        Set(items.filter { !$0.isLocked }.map(\.id))
    }
}
