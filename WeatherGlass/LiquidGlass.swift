import SwiftUI

struct GlassBlob: View {
    var color: Color
    var size: CGFloat
    var x: CGFloat
    var y: CGFloat

    var body: some View {
        Circle()
            .fill(color.opacity(0.55))
            .frame(width: size, height: size)
            .blur(radius: size * 0.42)
            .offset(x: x, y: y)
    }
}

struct Backdrop: View {
    var seed: Int

    var body: some View {
        ZStack {
            LinearGradient(
                colors: palette,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            GlassBlob(color: Color(red: 0.36, green: 0.85, blue: 0.98), size: 300, x: -90, y: -180)
            GlassBlob(color: Color(red: 0.62, green: 0.52, blue: 1.0), size: 280, x: 120, y: -40)
            GlassBlob(color: Color(red: 0.98, green: 0.62, blue: 0.78), size: 260, x: -110, y: 210)
            GlassBlob(color: Color(red: 0.45, green: 0.96, blue: 0.82), size: 220, x: 130, y: 300)
        }
        .ignoresSafeArea()
        .blur(radius: 18)
        .overlay(
            Color.black.opacity(0.12).ignoresSafeArea()
        )
    }

    private var palette: [Color] {
        switch seed % 3 {
        case 0: return [Color(red: 0.05, green: 0.16, blue: 0.36), Color(red: 0.09, green: 0.10, blue: 0.28)]
        case 1: return [Color(red: 0.06, green: 0.22, blue: 0.30), Color(red: 0.10, green: 0.12, blue: 0.30)]
        default: return [Color(red: 0.15, green: 0.10, blue: 0.30), Color(red: 0.05, green: 0.16, blue: 0.34)]
        }
    }
}

struct GlassCard<Content: View>: View {
    var content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.70), Color.white.opacity(0.10), Color.white.opacity(0.30)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .shadow(color: Color.black.opacity(0.28), radius: 22, x: 0, y: 14)
            .shadow(color: Color.white.opacity(0.10), radius: 2, x: 0, y: -1)
    }
}

struct GlassButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(configuration.isPressed ? 0.10 : 0.26))
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.55), lineWidth: 1)
                }
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
