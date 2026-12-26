import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    /// A color that follows light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

enum Theme {
    static let background = Color(light: 0xFFFFFF, dark: 0x1B0E0F)
    static let soft = Color(light: 0xFBF3EA, dark: 0x2A1719)
    static let ink = Color(light: 0x2A1113, dark: 0xF8ECE3)
    static let dim = Color(light: 0x6F5153, dark: 0xC9AEAA)
    static let line = Color(light: 0xE6D6D2, dark: 0x4A2B2D)
    static let mapRed = Color(light: 0xA81F2B, dark: 0x7A1620)
    static let boxFill = Color(light: 0xA81F2B, dark: 0xE2606B)
    static let action = Color(light: 0x0B6B66, dark: 0x6FD3C9)
    static let onAction = Color(light: 0xFFFFFF, dark: 0x06302D)
    /// Dark behind the anatomy, so bone, muscle and organ all stand out.
    static let stage = Color(light: 0x2B1418, dark: 0x120708)
    static let bone = Color(light: 0xFBEEDD, dark: 0xFBEEDD)
    static let onBone = Color(light: 0x7A1620, dark: 0x7A1620)
    static let pin = Color(light: 0xF0B41C, dark: 0xF0B41C)
    /// Around what the learner recalled in a quiz.
    static let known = Color(light: 0x2FA866, dark: 0x45C27E)
    static let cord = Color(light: 0xD9BF9C, dark: 0xD9BF9C)

    /// Badge colors for bone, muscle, organ, symptom and care.
    static let slotBackground: [Color] = [
        Color(light: 0xECD6B4, dark: 0xECD6B4),
        Color(light: 0xA81F2B, dark: 0xA81F2B),
        Color(light: 0x5E2750, dark: 0x5E2750),
        Color(light: 0xF0B41C, dark: 0xF0B41C),
        Color(light: 0x0B6B66, dark: 0x0B6B66),
    ]
    static let slotForeground: [Color] = [
        Color(light: 0x3A2410, dark: 0x3A2410),
        .white,
        .white,
        Color(light: 0x33230A, dark: 0x33230A),
        .white,
    ]
}

/// Filled primary button.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fill = Theme.action
    var text = Theme.onAction

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(text)
            .padding(.horizontal, 22)
            .frame(minHeight: 52)
            .background(fill, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 16))
            .hoverEffect(.highlight)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}

/// Outlined secondary button.
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 14))
            .hoverEffect(.highlight)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Marks something as memorized. Green when it is.
struct KnownButton: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("외웠음", systemImage: "checkmark")
                .labelStyle(.iconOnly)
                .font(.title3.weight(.heavy))
                .foregroundStyle(isOn ? Color.white : Theme.known)
                .frame(width: 44, height: 44)
                .background(isOn ? Theme.known : .clear, in: Circle())
                .overlay(Circle().strokeBorder(Theme.known, lineWidth: 2.5))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: isOn) { _, new in new }
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

/// Six small bars showing the review box of an item.
struct BoxDots: View {
    let box: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(1...6, id: \.self) { level in
                RoundedRectangle(cornerRadius: 3)
                    .fill(level <= box ? Theme.boxFill : Theme.line)
                    .frame(width: 9, height: 16)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("6단계 중 \(box)단계")
    }
}

/// Label for a chain or card in lists. Every line stays on one line, so rows have a known height.
struct ItemRow: View {
    @Environment(Store.self) private var store
    @AppStorage(TermOrder.key) private var order = TermOrder.initial
    let item: StudyItem

    var body: some View {
        let term = order.pair(item.title, item.titleEn)

        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(term.first)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                if let second = term.second {
                    Text(second)
                        .font(.body)
                        .foregroundStyle(Theme.ink)
                }
                Text(store.subtitle(for: item))
                    .font(.body)
                    .foregroundStyle(Theme.dim)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 8)
            BoxDots(box: store.review(for: item)?.box ?? 0)
        }
        .contentShape(Rectangle())
    }
}

/// Steps the text down from the reader's own size until the content fits the height it is given,
/// so nothing runs off a screen that does not scroll. It never goes below the standard size.
struct Fitted<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            content.dynamicTypeSize(...DynamicTypeSize.xxLarge)
            content.dynamicTypeSize(...DynamicTypeSize.xLarge)
            content.dynamicTypeSize(...DynamicTypeSize.large)
        }
    }
}

/// Which of the two names of a thing comes first: the original medical term or the Korean one.
enum TermOrder: String, CaseIterable {
    case original, korean, koreanOnly

    static let key = "termOrder"

    /// The original term leads, since charts and wards use it. Whoever had turned it off keeps it off.
    static var initial: TermOrder {
        UserDefaults.standard.object(forKey: "showsOriginal") as? Bool == false ? .koreanOnly : .original
    }

    var title: String {
        switch self {
        case .original: return String(localized: "원어 먼저")
        case .korean: return String(localized: "한글 먼저")
        case .koreanOnly: return String(localized: "한글만")
        }
    }

    /// The name to show large, and the one to show under it.
    func pair(_ korean: String, _ original: String?) -> (first: String, second: String?) {
        guard let original, !original.isEmpty, self != .koreanOnly else { return (korean, nil) }
        return self == .original ? (original, korean) : (korean, original)
    }

    /// The one name there is room for on a button.
    func name(_ korean: String, _ original: String?) -> String { pair(korean, original).first }

    /// The same without the abbreviation or the older term in brackets.
    func shortName(_ korean: String, _ original: String?) -> String {
        name(korean, original).prefix { $0 != "(" }.trimmingCharacters(in: .whitespaces)
    }
}

/// Identifiable wrappers used to present the session and the editor.
struct SessionRequest: Identifiable {
    let id = UUID()
    let itemIDs: [String]
}

struct EditorRequest: Identifiable {
    let id = UUID()
    var item: StudyItem?
    var region: BodyRegion
}

/// Opens the study session and the chain editor from anywhere.
@Observable
final class Router {
    var session: SessionRequest?
    var editor: EditorRequest?

    func study(_ itemIDs: [String]) {
        guard !itemIDs.isEmpty else { return }
        session = SessionRequest(itemIDs: itemIDs)
    }
}
