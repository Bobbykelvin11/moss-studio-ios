import SwiftUI

enum Theme {
    static let bg = Color(red: 0.05, green: 0.05, blue: 0.08)
    static let card = Color(red: 0.10, green: 0.10, blue: 0.15)
    static let cardHi = Color(red: 0.15, green: 0.14, blue: 0.22)
    static let accent = Color(red: 0.72, green: 0.38, blue: 1.0)
    static let accent2 = Color(red: 1.0, green: 0.36, blue: 0.62)
    static let good = Color(red: 0.25, green: 0.85, blue: 0.55)
    static let warn = Color(red: 1.0, green: 0.72, blue: 0.25)
    static let bad = Color(red: 1.0, green: 0.38, blue: 0.40)
    static let textDim = Color.white.opacity(0.62)
    static var gradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct Card<Content: View>: View {
    var title: String? = nil
    var systemImage: String? = nil
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                HStack(spacing: 8) {
                    if let systemImage { Image(systemName: systemImage).foregroundStyle(Theme.accent) }
                    Text(title).font(.headline).foregroundStyle(.white)
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 1))
    }
}

struct GradientButtonStyle: ButtonStyle {
    var enabled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(enabled ? AnyShapeStyle(Theme.gradient) : AnyShapeStyle(Color.gray.opacity(0.35)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct Banner: View {
    enum Kind { case error, info, success }
    let text: String
    var kind: Kind = .error
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: kind == .error ? "exclamationmark.triangle.fill" : kind == .success ? "checkmark.circle.fill" : "info.circle.fill")
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(kind == .error ? Theme.bad : kind == .success ? Theme.good : Theme.warn)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((kind == .error ? Theme.bad : kind == .success ? Theme.good : Theme.warn).opacity(0.12),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
