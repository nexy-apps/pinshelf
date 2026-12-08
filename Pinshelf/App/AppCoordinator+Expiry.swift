import Foundation
import PinshelfCore

/// 棚の期限（期限が来たら、ロックしていないものを外す）
extension AppCoordinator {
    /// 期限を確かめる間隔（秒）
    private static let expiryCheckInterval: TimeInterval = 60

    /// 期限のある棚があるときだけ、決まった間隔で確かめるタイマーを動かす（棚が変わるたびに呼ぶ）
    func updateExpiryTimer() {
        let needsTimer = shelves.contains { $0.state.expiry != nil }
        guard needsTimer != (expiryTimer != nil) else { return }
        expiryTimer?.invalidate()
        expiryTimer = nil
        guard needsTimer else { return }
        let timer = Timer(timeInterval: Self.expiryCheckInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.expireShelves()
            }
        }
        // 少し遅れてもよいので、まとめて動かしてよいことにする（電池のため）
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        expiryTimer = timer
    }

    /// 期限が来た棚から、ロックしていないものを外す（隠しているお気に入りの棚も）
    ///
    /// 外したものは、⌘Z（棚を閉じるまで）と「最近閉じた棚」から戻せる。ファイルそのものは消さない。
    /// 外すと棚の中身が変わるので、保存とタイマーの見直しは、そちら（shelvesDidChange）で行われる。
    func expireShelves(at date: Date = .now) {
        // 外すと空になった棚が閉じて一覧から抜けることがあるので、写しを回す
        var didRecord = false
        for shelf in shelves {
            guard var removed = shelf.expireIfNeeded(at: date) else { continue }
            // 開き直したときに今の棚と重ならないよう、別の棚として覚える（隠す・画面端の棚・期限は、開き直すときに外す）
            removed.id = UUID()
            removed.isFavorite = false
            recentShelves.record(removed, closedAt: date)
            didRecord = true
        }
        if didRecord {
            persistence.scheduleSave()
        }
    }
}
