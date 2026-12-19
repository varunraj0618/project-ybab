import SwiftUI

/// Liquid Glass surfaces. Uses native `.glassEffect()` when the iOS 26 SDK is present
/// (`compiler(>=6.2)`), and a frosted-material fallback on Xcode 16 / iOS 17–18.
enum LiquidGlass {
    static let cardRadius: CGFloat = 22
    static let pillRadius: CGFloat = 28
}

struct LiquidGlassCardModifier: ViewModifier {
    var radius: CGFloat = LiquidGlass.cardRadius
    var tint: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .padding(16)
                .glassEffect(glass, in: shape)
        } else {
            fallback(content, shape)
        }
        #else
        fallback(content, shape)
        #endif
    }

    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    private var glass: Glass {
        var value = Glass.regular
        if let tint { value = value.tint(tint) }
        return value
    }
    #endif

    private func fallback(_ content: Content, _ shape: RoundedRectangle) -> some View {
        content
            .padding(16)
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if let tint { shape.fill(tint.opacity(0.18)) }
                    shape.fill(LinearGradient(colors: [Color.white.opacity(0.14), Color.clear], startPoint: .top, endPoint: .center))
                }
            }
            .overlay { shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1) }
            .shadow(color: Color.black.opacity(0.28), radius: 16, y: 8)
    }
}

struct LiquidGlassPillModifier: ViewModifier {
    var tint: Color? = nil

    func body(content: Content) -> some View {
        let shape = Capsule(style: .continuous)
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(glass, in: shape)
        } else {
            fallback(content, shape)
        }
        #else
        fallback(content, shape)
        #endif
    }

    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    private var glass: Glass {
        var value = Glass.regular
        if let tint { value = value.tint(tint) }
        return value.interactive()
    }
    #endif

    private func fallback(_ content: Content, _ shape: Capsule) -> some View {
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    if let tint { shape.fill(tint.opacity(0.2)) }
                }
            }
            .overlay { shape.strokeBorder(Color.white.opacity(0.24), lineWidth: 1) }
            .shadow(color: Color.black.opacity(0.22), radius: 12, y: 6)
    }
}

extension View {
    func liquidGlassCard(radius: CGFloat = LiquidGlass.cardRadius, tint: Color? = nil) -> some View {
        modifier(LiquidGlassCardModifier(radius: radius, tint: tint))
    }

    func liquidGlassPill(tint: Color? = nil) -> some View {
        modifier(LiquidGlassPillModifier(tint: tint))
    }
}

struct AccentGlassCard<Content: View>: View {
    var accent: Color
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 0) {
            accent
                .frame(width: 5)
                .shadow(color: accent.opacity(0.55), radius: 8)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .liquidGlassCard()
    }
}
