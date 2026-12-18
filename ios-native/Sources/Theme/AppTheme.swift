import SwiftUI
import UIKit

enum AppTheme {
    static let bg = Color(hex: "#07070E")
    static let s1 = Color(hex: "#111221")
    static let s2 = Color(hex: "#181A2E")
    static let s3 = Color(hex: "#21243E")
    static let border = Color.white.opacity(0.08)

    static let violet = Color(hex: "#8B7BFF")
    static let violetSoft = Color(hex: "#A78BFA")
    static let gold = Color(hex: "#F5C842")
    static let emerald = Color(hex: "#34D399")
    static let coral = Color(hex: "#F87171")
    static let amber = Color(hex: "#FFAD4F")
    static let cyan = Color(hex: "#22D3EE")

    static let textPrimary = Color.white
    static let textSecondary = Color(hex: "#A5ABC4")
    static let textMuted = Color(hex: "#727894")
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

struct CardSurfaceModifier: ViewModifier {
    var background: Color = AppTheme.s1
    var borderColor: Color = AppTheme.border
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(background)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(borderColor, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func cardSurface(
        background: Color = AppTheme.s1,
        borderColor: Color = AppTheme.border,
        cornerRadius: CGFloat = 18
    ) -> some View {
        modifier(CardSurfaceModifier(background: background, borderColor: borderColor, cornerRadius: cornerRadius))
    }
}

@MainActor
enum HapticEngine {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle, enabled: Bool) {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType, enabled: Bool) {
        guard enabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }

    static func selection(enabled: Bool) {
        guard enabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

struct ConfettiCanvasView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let trigger: Int

    private struct Particle {
        let x: Double
        let speedX: Double
        let speedY: Double
        let size: Double
        let color: Color
        let rotationSpeed: Double
    }

    private let particles: [Particle] = (0..<42).map { idx in
        let colors = [AppTheme.violet, AppTheme.gold, AppTheme.emerald, AppTheme.cyan, AppTheme.amber]
        return Particle(
            x: Double((idx * 37) % 100) / 100.0,
            speedX: Double(((idx * 19) % 40) - 20) * 3.2,
            speedY: 160 + Double((idx * 23) % 160),
            size: 6 + Double(idx % 6),
            color: colors[idx % colors.count],
            rotationSpeed: Double((idx % 7) - 3) * 1.4
        )
    }

    @State private var startDate: Date = .now

    var body: some View {
        Group {
            if reduceMotion {
                EmptyView()
            } else {
                TimelineView(.animation) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(startDate)
                    Canvas { context, size in
                        guard elapsed < 2.2 else { return }
                        let fade = max(0, 1.0 - (elapsed / 2.2))
                        for p in particles {
                            let px = p.x * size.width + p.speedX * elapsed
                            let py = -16 + p.speedY * elapsed + 95 * elapsed * elapsed
                            guard py < size.height + 24 else { continue }
                            var ctx = context
                            ctx.opacity = fade
                            ctx.translateBy(x: px, y: py)
                            ctx.rotate(by: .radians(p.rotationSpeed * elapsed))
                            let rect = CGRect(x: -p.size / 2, y: -p.size / 2, width: p.size, height: p.size * 0.65)
                            ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(p.color))
                        }
                    }
                }
                .allowsHitTesting(false)
                .onChange(of: trigger) { _, _ in
                    startDate = .now
                }
                .onAppear {
                    startDate = .now
                }
            }
        }
    }
}
