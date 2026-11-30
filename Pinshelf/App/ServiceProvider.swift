import AppKit
import os
import PinshelfCore

/// サービスのメニュー（Finder などの右クリック →「サービス」）から棚に入れる
///
/// 項目と受け取る種類は、project.yml の Info.plist の NSServices に書いてある。英語の項目名は en.lproj/ServicesMenu.strings。
/// ドラッグしなくても棚に入れられる。許可は要らない。
/// - 「Pinshelf の棚に入れる…」: カーソルの位置に棚の一覧のメニューを出し、選んだ棚に入れる（棚がなければ、新しい棚に入れる）
/// - 「Pinshelf の新しい棚に入れる」: カーソルの位置に新しい棚を開いて入れる
///
/// サービスの項目は Info.plist に書いた決まったものしか出せない（棚の一覧を項目に並べる・棚がないときに項目を隠す、はできない）ので、
/// 棚を選ぶのは、項目を選んだあとに出す Pinshelf のメニューで行う。
final class ServiceProvider: NSObject {
    private static let logger = Logger(pinshelf: "services")
    private let coordinator: AppCoordinator

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    /// サービスの受け口として登録する（アプリを動かし始めたときに 1 回）
    func register() {
        NSApp.servicesProvider = self
        // 項目を足した版を入れたあと、サービスのメニューに出るように、一覧を作り直してもらう
        NSUpdateDynamicServices()
    }

    /// 「Pinshelf の棚に入れる…」
    @objc func addToShelf(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let contents = read(pasteboard, error: error) else { return }
        // 呼び出し元のアプリは、ここから戻るまで返事を待っている。メニューを出すのは、戻ってからにする
        DispatchQueue.main.async { [coordinator] in
            coordinator.deliverChoosingShelf(contents)
        }
    }

    /// 「Pinshelf の新しい棚に入れる」
    @objc func addToNewShelf(_ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let contents = read(pasteboard, error: error) else { return }
        coordinator.deliver(contents, below: nil, to: .newShelf)
    }

    /// 受け取ったものを、棚に入れる形で読む（入れられるものがなければ nil）
    private func read(_ pasteboard: NSPasteboard, error: AutoreleasingUnsafeMutablePointer<NSString?>) -> [ShelfItemContent]? {
        let contents = PasteboardReader.contents(from: pasteboard)
        guard !contents.isEmpty else {
            error.pointee = String(localized: "棚に入れられるもの（ファイル・テキスト・リンク）がありません") as NSString
            Self.logger.notice("サービスから受け取ったものに、棚に入れられるものがありませんでした: \(pasteboard.types?.map(\.rawValue) ?? [], privacy: .public)")
            return nil
        }
        return contents
    }
}
