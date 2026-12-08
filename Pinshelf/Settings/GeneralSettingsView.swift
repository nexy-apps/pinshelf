import PinshelfCore
import SwiftUI

/// 「一般」のタブ: 言語・起動・メニューバーとクリップボード・アップデートとバージョン
struct GeneralSettingsView: View {
    let launchAtLogin: LaunchAtLogin
    let updates: AppUpdates

    @AppStorage(ShelfBehaviorSettings.Key.inboxDestination)
    private var inboxDestination: InboxDestination = ShelfBehaviorSettings.defaults.inboxDestination
    @AppStorage(ShelfBehaviorSettings.Key.clipboardShortcut)
    private var clipboardShortcut: ClipboardShortcut = ShelfBehaviorSettings.defaults.clipboardShortcut
    @State private var language = InterfaceLanguage.setting.value

    var body: some View {
        SettingsPane {
            Section("言語") {
                OptionPicker(
                    "言語",
                    info: "Pinshelf の画面の言語です。「自動」なら、Mac の言語（システム設定の「一般」→「言語と地域」のいちばん上の言語）が日本語のときは日本語、それ以外のときは English で出ます。",
                    selection: $language
                )
                // 画面の言語は起動したときに決めるので、開き直すまでは変わらない。
                // 案内は、選んだ言語（開き直したあとの言語）で出す（いまの言語が読めない人でも分かるように）
                let next = InterfaceLanguage.next(for: language)
                if next != InterfaceLanguage.current {
                    HStack(alignment: .firstTextBaseline) {
                        Label(
                            InterfaceLanguage.localized("Pinshelf を開き直すと、選んだ言語になります。", in: next),
                            systemImage: "arrow.clockwise.circle.fill"
                        )
                        .font(.callout)
                        Spacer()
                        Button(InterfaceLanguage.localized("開き直す", in: next)) {
                            AppRelaunch.relaunch()
                        }
                    }
                }
            }
            .onChange(of: language) { _, newValue in
                guard InterfaceLanguage.setting.value != newValue else { return }
                InterfaceLanguage.setting.value = newValue
            }

            Section("起動") {
                Toggle(isOn: Binding(
                    get: { launchAtLogin.isRegistered },
                    set: { launchAtLogin.setEnabled($0) }
                )) {
                    SettingTitle(
                        "ログイン時に起動",
                        info: "Mac にログインしたときに、Pinshelf をメニューバーに出します。システム設定の「一般」→「ログイン項目」でも切り替えられます。"
                    )
                }

                if launchAtLogin.needsApproval {
                    HStack(alignment: .firstTextBaseline) {
                        Label("システム設定の「ログイン項目」で許可すると、ログイン時に起動します。", systemImage: "exclamationmark.triangle.fill")
                            .symbolRenderingMode(.multicolor)
                            .font(.callout)
                        Spacer()
                        Button("ログイン項目を開く") {
                            launchAtLogin.openSystemSettings()
                        }
                    }
                }

                if let message = launchAtLogin.errorMessage {
                    Label(message, systemImage: "xmark.octagon.fill")
                        .symbolRenderingMode(.multicolor)
                        .font(.callout)
                }
            }

            Section("メニューバーとクリップボード") {
                OptionPicker(
                    "入れる棚",
                    info: "メニューバーの Pinshelf のアイコンに落としたときと、「クリップボードから棚へ」で入れるときに、どの棚に入れるかです。アイコンへは、ファイル・テキスト・リンクを落とせます（棚から運んできたものは移動、⌥ を押すとコピー）。",
                    selection: $inboxDestination
                )
                SettingsNote(inboxDestination.explanation)
                OptionPicker(
                    "クリップボードから棚へ",
                    info: "どのアプリを使っていても、このショートカットでコピー中のものを棚に入れます。メニューバーのメニューからも選べます。棚の上では ⌘V で、その棚に貼り付けられます。",
                    selection: $clipboardShortcut
                )
                SettingsNote(clipboardShortcut.explanation)
            }

            Section {
                // 更新の機能を使えるビルドだけ（公開鍵の入っていないビルドでは、版だけを出す）
                if updates.isAvailable {
                    Toggle(isOn: Binding(
                        get: { updates.checksAutomatically },
                        set: { updates.setChecksAutomatically($0) }
                    )) {
                        SettingTitle(
                            "アップデートを自動で確かめる",
                            info: "1 時間に 1 回、GitHub に新しいバージョンがないかを確かめます。見つかると、メニューバーのアイコンの右下に下向きの矢印の印が付き、メニューのいちばん上からアップデートできます（画面には割り込みません）。オフにしても、メニューの「アップデートを確認…」でいつでも確かめられます。"
                        )
                    }
                }
                LabeledContent("バージョン") {
                    HStack(spacing: 10) {
                        Text(Self.version)
                        if updates.isAvailable {
                            Button("アップデートを確認…") { updates.check() }
                                .disabled(!updates.canCheck)
                        }
                    }
                }
            } header: {
                Text("アップデート")
            } footer: {
                if updates.isAvailable {
                    SettingsNote(Self.lastCheckNote(updates.lastCheckDate))
                } else {
                    SettingsNote("このビルドには、アップデートを確かめる鍵が入っていないので、アップデートの確認は使えません。")
                }
            }
        }
        // システム設定で変えられることがあるので、開いたとき・戻ってきたときに問い合わせ直す
        .onAppear(perform: refreshSystemState)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshSystemState()
        }
    }

    /// macOS と更新の仕組みに、今の状態を聞き直す（ログイン項目・言語・自動で確かめるか・最後に確かめた日時）
    private func refreshSystemState() {
        launchAtLogin.refresh()
        updates.refresh()
        let storedLanguage = InterfaceLanguage.setting.value
        if language != storedLanguage {
            language = storedLanguage
        }
    }

    /// 最後に確かめた日時の説明
    private static func lastCheckNote(_ date: Date?) -> LocalizedStringResource {
        guard let date else { return "まだ確かめていません。" }
        return "最後に確かめた日時：\(date.formatted(date: .abbreviated, time: .shortened))"
    }

    /// 版（1.0.0 より前は「（β 版）」を付ける。書き方は Pinshot と同じ「β 版」）
    private static var version: String {
        let version = Bundle.main.shortVersion ?? "—"
        return AppVersion.isBeta(version) ? String(localized: "\(version)（β 版）") : version
    }
}
