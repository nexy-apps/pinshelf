import Foundation
import Testing
@testable import PinshelfCore

@Suite("棚の期限")
struct ShelfExpiryTests {
    /// 東京の暦（日付の境目をはっきりさせるため）
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    @Test("「今日だけ」は次の 0 時まで")
    func todayEndsAtMidnight() {
        let expiry = ShelfExpiry(option: .today, from: date(2026, 11, 30, 15, 20), calendar: calendar)
        #expect(expiry.expiresAt == date(2026, 12, 1, 0))
    }

    @Test("3 日・1 週間は、選んだときからの日数")
    func daysFromNow() {
        let now = date(2026, 11, 30, 9)
        #expect(ShelfExpiry(option: .threeDays, from: now, calendar: calendar).expiresAt == date(2026, 12, 3, 9))
        #expect(ShelfExpiry(option: .oneWeek, from: now, calendar: calendar).expiresAt == date(2026, 12, 7, 9))
    }

    @Test("期限の時刻を過ぎたら、期限が来たことになる")
    func expires() {
        let expiry = ShelfExpiry(option: .today, expiresAt: date(2026, 12, 1, 0))
        #expect(!expiry.isExpired(at: date(2026, 11, 30, 23, 59)))
        #expect(expiry.isExpired(at: date(2026, 12, 1, 0)))
    }

    @Test("残りの時間は、いちばん大きい単位で切り上げる")
    func remaining() {
        let expiry = ShelfExpiry(option: .oneWeek, expiresAt: date(2026, 12, 7, 9))
        #expect(expiry.remaining(at: date(2026, 12, 7, 8, 30)) == .minutes(30))
        #expect(expiry.remaining(at: date(2026, 12, 7, 8, 59)) == .minutes(1))
        #expect(expiry.remaining(at: date(2026, 12, 7, 8, 59, 59)) == .minutes(1))
        #expect(expiry.remaining(at: date(2026, 12, 7, 8, 1)) == .minutes(59))
        #expect(expiry.remaining(at: date(2026, 12, 7, 8, 0, 59)) == .hours(1))
        #expect(expiry.remaining(at: date(2026, 12, 7, 4, 10)) == .hours(5))
        #expect(expiry.remaining(at: date(2026, 12, 5, 10)) == .hours(47))
        #expect(expiry.remaining(at: date(2026, 12, 5, 9, 59, 59)) == .days(2))
        #expect(expiry.remaining(at: date(2026, 11, 30, 9)) == .days(7))
        #expect(expiry.remaining(at: date(2026, 12, 7, 9)) == .expired)
        #expect(expiry.remaining(at: date(2026, 12, 7, 9, 0, 1)) == .expired)
    }

    @Test("期限が来たときは、ロックしたもの以外を外す")
    func removesUnlocked() {
        var shelf = Shelf()
        let added = shelf.add([.text("a"), .text("b"), .text("c")])
        shelf.setLocked(true, ids: [added[1].id])
        #expect(shelf.idsRemovedOnExpiry == [added[0].id, added[2].id])
    }

    @Test("メモと期限を保存して戻せる。前の形式（ない）も読める")
    func storedRoundTrip() throws {
        let expiry = ShelfExpiry(option: .threeDays, expiresAt: Date(timeIntervalSince1970: 2_000_000))
        let stored = StoredShelfWindow(id: UUID(), frame: CGRect(x: 0, y: 0, width: 300, height: 200), shelf: StoredShelf(), note: "金曜までに送る", expiry: expiry)
        let data = try JSONEncoder().encode(stored)
        let decoded = try JSONDecoder().decode(StoredShelfWindow.self, from: data)
        #expect(decoded.note == "金曜までに送る")
        #expect(decoded.expiry == expiry)

        // メモ・期限のキーを除いた（前の形式の）ものは、なしで読む
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["note"] = nil
        object["expiry"] = nil
        let legacy = try JSONDecoder().decode(StoredShelfWindow.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(legacy.note == nil)
        #expect(legacy.expiry == nil)

        // 壊れた期限が入っていても、なしとして読み込める
        object["expiry"] = ["option": "broken"]
        let brokenExpiry = try JSONDecoder().decode(StoredShelfWindow.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(brokenExpiry.expiry == nil)
    }
}
