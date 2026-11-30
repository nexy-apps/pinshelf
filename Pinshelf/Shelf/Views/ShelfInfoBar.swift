import PinshelfCore
import SwiftUI

/// 見出しの下の欄: 棚のひとことメモと、期限までの残り
///
/// メモは … メニューの「メモを書く…」で、ここに直接入力する。メモをダブルクリックしても書き直せる。
/// メモと期限が横に並びきらないとき（狭い棚・長いメモ）と、メモを入力しているときは、期限をメモの下の行に回す。
struct ShelfInfoBar: View {
    let state: ShelfState
    let actions: ShelfActions

    var body: some View {
        Group {
            if state.isEditingNote {
                // 入力欄は幅いっぱいに使う（期限は下の行）
                stacked
            } else {
                // 1 行に収まるなら横に並べ、収まらなければ 2 行にする
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        note
                        Spacer(minLength: 0)
                        expiry
                    }
                    stacked
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    /// メモの下に期限を置いた 2 行
    private var stacked: some View {
        VStack(alignment: .leading, spacing: 3) {
            note
            expiry
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var note: some View {
        if state.isEditingNote {
            InlineEditField(placeholder: "メモ（例: 金曜までに送る）", initialText: state.note, commit: actions.commitNote, cancel: actions.cancelEditing)
        } else if let note = state.note {
            Label {
                Text(note)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } icon: {
                Image(systemName: "note.text")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .help(String(localized: "\(note)（ダブルクリックで書き直す）"))
            .contentShape(Rectangle())
            .onTapGesture(count: 2, perform: actions.beginEditNote)
        }
    }

    @ViewBuilder
    private var expiry: some View {
        if let expiry = state.expiry {
            ExpiryBadge(expiry: expiry)
        }
    }
}

/// 自動で片付けるまでの残り（「✨ あと 5 時間で片付け」）。1 分ごとに描き直す（コードでは「期限」と呼ぶ）
///
/// 棚の背景（半透明）の上でも読めるよう、色を付けた丸い札の上に、ふつうの文字色で書く。色は印と札の地・縁に使う。
/// 残りが 1 時間を切ったら、赤にして目立たせる。
struct ExpiryBadge: View {
    let expiry: ShelfExpiry

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let remaining = expiry.remaining(at: context.date)
            let tint = Self.tint(for: remaining)
            HStack(spacing: 3) {
                Image(systemName: "sparkles")
                    .foregroundStyle(tint)
                    .fontWeight(.bold)
                Text(Self.text(for: remaining))
                    .foregroundStyle(.primary)
            }
            .font(.caption.weight(.semibold).monospacedDigit())
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(tint.opacity(0.18), in: Capsule())
            .overlay(Capsule().strokeBorder(tint.opacity(0.55), lineWidth: 1))
            .help("時間が来たら、ロックしていないものを棚から自動で外します（ファイルは消しません。⌘Z と「最近閉じた棚」から戻せます）")
        }
    }

    /// 札の色（残りが 1 時間を切ったら赤）
    private static func tint(for remaining: ShelfExpiry.Remaining) -> Color {
        switch remaining {
        case .expired, .minutes: .red
        case .hours, .days: .orange
        }
    }

    static func text(for remaining: ShelfExpiry.Remaining) -> String {
        switch remaining {
        case .expired: String(localized: "まもなく片付け")
        case .minutes(let minutes): String(localized: "あと \(minutes) 分で片付け")
        case .hours(let hours): String(localized: "あと \(hours) 時間で片付け")
        case .days(let days): String(localized: "あと \(days) 日で片付け")
        }
    }
}
