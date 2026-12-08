import AppKit
import SwiftUI

/// 棚の中で直接入力する、1 行の入力欄（見出しの名前・見出しの下のメモ）
///
/// 出たらすぐ入力でき、return で決める・esc でやめる。
/// 入力欄の外を押したとき（棚のほかの場所・ほかのウィンドウ・ほかのアプリ）と、棚がキーウィンドウでなくなったときも、入力したところまでで決める。
/// 棚は前面のアプリを変えない窓なので、外を押しても SwiftUI のフォーカスが外れないことがある。そのため、押したことを自分で見張る。
///
/// 日本語などを変換している途中（確定前）に外を押したときも、見えている文字（未変換のひらがなを含む）のまま決める。
/// フォーカスが外れると変換中の文字は入力欄から消えることがあるので、外を押した瞬間に見えている文字を読み、
/// フォーカスが外れたことによる確定（onChange）より先に、その文字で決める。
struct InlineEditField: View {
    let placeholder: LocalizedStringResource
    /// 入力欄に最初から入れておく文字
    let initialText: String?
    let commit: (String) -> Void
    let cancel: () -> Void
    @State private var draft = ""
    @FocusState private var isFocused: Bool
    /// 決めた・やめたあと（もう一度決めないため）
    @State private var isFinished = false
    /// 入力欄の外を押したこと・キーウィンドウでなくなったことの見張り
    @State private var outsideWatcher = OutsideInteractionWatcher()

    var body: some View {
        TextField(text: $draft) {
            Text(placeholder)
        }
        .textFieldStyle(.roundedBorder)
        .font(.caption)
        .focused($isFocused)
        // 入力欄と同じ枠のビューを置き、外を押したかを、その枠で見分ける
        .background(ViewAnchor { outsideWatcher.anchor = $0 })
        .onSubmit { finish { commit(draft) } }
        .onExitCommand { finish(cancel) }
        .onAppear {
            draft = initialText ?? ""
            isFocused = true
            // 外を押したときは、入力欄に見えている文字で決める（打った文字が draft に渡り切る前のことがあるため）
            outsideWatcher.start { liveText in finish { commit(liveText ?? draft) } }
        }
        .onDisappear { outsideWatcher.stop() }
        .onChange(of: isFocused) { _, focused in
            if !focused { finish { commit(draft) } }
        }
    }

    private func finish(_ action: () -> Void) {
        guard !isFinished else { return }
        isFinished = true
        outsideWatcher.stop()
        action()
    }
}

/// 入力欄の外を押したこと・入力欄のある窓がキーウィンドウでなくなったことを知らせる
@MainActor
private final class OutsideInteractionWatcher {
    /// 入力欄と同じ枠のビュー
    weak var anchor: NSView?
    private nonisolated(unsafe) var monitors: [Any] = []
    private nonisolated(unsafe) var resignObserver: (any NSObjectProtocol)?

    deinit {
        monitors.forEach(NSEvent.removeMonitor)
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
        }
    }

    /// - Parameter onOutside: 外を押した・キーウィンドウでなくなったとき。入力欄に見えている文字を渡す（読めなければ nil）
    func start(onOutside: @escaping @MainActor (String?) -> Void) {
        stop()
        // Pinshelf の中で押した: 入力欄の枠の外なら決める（ほかの棚・設定などの窓で押したときも）
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] event in
            if let self, self.isOutside(event) {
                // 見えている文字を読んで、すぐに決める（フォーカスが外れたことによる確定より先に）。
                // 押したことの処理（棚の中のものを選ぶなど）は、そのまま続ける
                onOutside(self.endEditing())
            }
            return event
        }) {
            monitors.append(local)
        }
        // ほかのアプリで押した（アクセシビリティの権限は要らない）
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { onOutside(self?.endEditing()) }
        }) {
            monitors.append(global)
        }
        // 棚がキーウィンドウでなくなった（⌘Tab でほかのアプリへ移ったときなど）
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            // 窓そのものはメインスレッドの外へ渡せないので、どの窓かだけを渡す
            let sender = (notification.object as AnyObject?).map(ObjectIdentifier.init)
            MainActor.assumeIsolated {
                guard let self, let window = self.anchor?.window, sender == ObjectIdentifier(window) else { return }
                onOutside(self.endEditing())
            }
        }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
        }
        resignObserver = nil
    }

    /// 入力を終える: 入力欄に見えている文字を読み、入力の区切りを付ける（打った文字を、入力欄の外へ渡し切る）
    /// - Returns: 入力欄に見えている文字（変換中の文字も含む。入力中でなければ nil）
    private func endEditing() -> String? {
        guard let window = anchor?.window else { return nil }
        // 入力中は、窓の first responder が文字を編集している部品（field editor）になっている。
        // 変換中の文字（marked text）も、この部品の文字に含まれているので、区切りを付ける前に読む
        let text = (window.firstResponder as? NSText)?.string
        window.makeFirstResponder(nil)
        return text
    }

    /// 入力欄の枠の外で押したか
    private func isOutside(_ event: NSEvent) -> Bool {
        guard let anchor, let window = anchor.window else { return false }
        guard event.window === window else { return true }
        let point = anchor.convert(event.locationInWindow, from: nil)
        return !anchor.bounds.contains(point)
    }
}

/// SwiftUI の部品と同じ枠の AppKit のビューを渡す（窓と枠を調べるため）
private struct ViewAnchor: NSViewRepresentable {
    let onMake: (NSView) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        onMake(view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
