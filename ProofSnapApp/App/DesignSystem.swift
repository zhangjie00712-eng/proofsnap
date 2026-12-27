import SwiftUI
import UIKit

enum AppColors {
    static let canvas = Color(hex: "#F6F7F9")
    static let card = Color.white
    static let ink = Color(hex: "#0F172A")
    static let inkSecondary = Color(hex: "#475569")
    static let border = Color(hex: "#E2E8F0")
    static let accent = Color(hex: "#EA580C")        // Safety Orange
    static let accentPressed = Color(hex: "#C2410C")
    static let verified = Color(hex: "#16A34A")      // Verified Green
    static let alert = Color(hex: "#DC2626")         // Alert Red
    static let cameraChrome = Color(hex: "#0B0F17")  // High-contrast camera chrome
    static let beforeBadge = Color(hex: "#334155")
    static let afterBadge = Color(hex: "#16A34A")
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0; g = 0; b = 0
        }
        self.init(red: r, green: g, blue: b)
    }
}

extension UIColor {
    convenience init(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        if cleaned.count == 6 {
            let r = CGFloat((int >> 16) & 0xFF) / 255.0
            let g = CGFloat((int >> 8) & 0xFF) / 255.0
            let b = CGFloat(int & 0xFF) / 255.0
            self.init(red: r, green: g, blue: b, alpha: 1.0)
        } else {
            self.init(red: 0.86, green: 0.15, blue: 0.15, alpha: 1.0)
        }
    }
}

enum L10n {
    static func tr(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        let pattern = NSLocalizedString(key, tableName: nil, bundle: .main, value: key, comment: "")
        return String(format: pattern, locale: .current, arguments: args)
    }
}

enum AppLinks {
    /// Update this single line once you enable GitHub Pages for the `docs/` folder.
    static let websiteBase = "https://zhangjie00712-eng.github.io/proofsnap"

    static var privacyPolicyURL: URL {
        URL(string: "\(websiteBase)/privacy.html")!
    }

    static var supportURL: URL {
        URL(string: "\(websiteBase)/support.html")!
    }

    static var termsOfUseURL: URL {
        URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    }
}

struct FieldPrimaryButtonStyle: ButtonStyle {
    var backgroundColor: Color = AppColors.accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(configuration.isPressed ? backgroundColor.opacity(0.85) : backgroundColor)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct FieldSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(AppColors.ink)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(configuration.isPressed ? AppColors.border.opacity(0.6) : Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppColors.border, lineWidth: 1.2)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct CardModifier: ViewModifier {
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppColors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppColors.border.opacity(0.85), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 2)
    }
}

extension View {
    func fieldCard(padding: CGFloat = 14) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

struct StatusPill: View {
    let status: JobStatus

    private var tint: Color {
        switch status {
        case .inProgress: return Color(hex: "#D97706")
        case .completed: return AppColors.verified
        case .invoiced: return Color(hex: "#2563EB")
        case .paid: return Color(hex: "#0F766E")
        }
    }

    var body: some View {
        Text(L10n.tr(status.localizationKey))
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(tint.opacity(0.12))
            )
    }
}

struct ProBadge: View {
    var body: some View {
        Text("PRO")
            .font(.system(size: 10, weight: .heavy))
            .foregroundColor(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(AppColors.accent))
    }
}

enum Haptics {
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}
