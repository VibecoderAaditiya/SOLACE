import SwiftUI

/// A soft ball of fur: a solid body with many short, curled hairs.
struct FurBall: View {
    let size: CGFloat

    var body: some View {
        Canvas { context, canvas in
            let center = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
            let rx = size * 0.465, ry = size * 0.41

            // Repeatable "random", so the fur does not jitter between redraws.
            func noise(_ i: Int, _ k: Int) -> CGFloat {
                let v = sin(Double(i) * 12.9898 + Double(k) * 78.233) * 43758.5453
                return CGFloat(v - v.rounded(.down))
            }
            func point(_ angle: CGFloat, _ scale: CGFloat) -> CGPoint {
                CGPoint(x: center.x + cos(angle) * rx * scale, y: center.y + sin(angle) * ry * scale)
            }
            func hair(_ base: CGPoint, _ angle: CGFloat, _ length: CGFloat, _ width: CGFloat,
                      _ curl: CGFloat, _ color: Color) {
                let mid = CGPoint(x: base.x + cos(angle) * length * 0.6, y: base.y + sin(angle) * length * 0.6)
                // The extra y makes the tips droop a little.
                let tip = CGPoint(x: mid.x + cos(angle + curl) * length * 0.55,
                                  y: mid.y + sin(angle + curl) * length * 0.55 + length * 0.18)
                let dx = -sin(angle) * width / 2, dy = cos(angle) * width / 2
                var path = Path()
                path.move(to: CGPoint(x: base.x + dx, y: base.y + dy))
                path.addQuadCurve(to: tip, control: CGPoint(x: mid.x + dx / 2, y: mid.y + dy / 2))
                path.addQuadCurve(to: CGPoint(x: base.x - dx, y: base.y - dy),
                                  control: CGPoint(x: mid.x - dx / 2, y: mid.y - dy / 2))
                context.fill(path, with: .color(color))
            }

            context.fill(Path(ellipseIn: CGRect(x: center.x - rx * 0.95, y: center.y - ry * 0.95,
                                                width: rx * 1.9, height: ry * 1.9)),
                         with: .color(.sage))
            for i in 0..<230 {
                let angle = (CGFloat(i) + noise(i, 1)) / 230 * 2 * .pi
                hair(point(angle, 0.9), angle, size * (0.045 + 0.035 * noise(i, 2)), size * 0.028,
                     (cos(angle) > 0 ? 1 : -1) * (0.3 + 0.8 * noise(i, 3)), .sage)
            }
            for i in 0..<260 {
                let angle = noise(i, 4) * 2 * .pi
                let spot = point(angle, noise(i, 5).squareRoot() * 0.9)
                let lit = (spot.y - center.y) + (spot.x - center.x) * 0.5 < 0
                hair(spot, angle, size * (0.04 + 0.02 * noise(i, 6)), size * 0.014,
                     (noise(i, 7) - 0.5) * 1.6,
                     lit ? Color.white.opacity(0.22) : Color.black.opacity(0.18))
            }
        }
        .frame(width: size * 1.2, height: size * 1.2)
    }
}

/// The Solace mascot. Its face follows the mood you pick.
struct BlobMascot: View {
    var mood: Mood? = nil
    var size: CGFloat = 140
    var eyesClosed = false
    // Arm angles in degrees from hanging down; positive raises the arm outwards.
    var leftArm = 18.0
    var rightArm = 18.0
    /// -1 or 1 lifts one foot while walking, 0 stands.
    var step = 0.0
    /// -1 or 1 stretches that arm to point, 0 neither.
    var pointingSide = 0.0

    @State private var blinking = false
    @State private var floating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var closed: Bool { eyesClosed || blinking }

    var body: some View {
        ZStack {
            // Leaf sprout, a nod to the app icon
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.2))
                .foregroundStyle(Color.sage)
                .rotationEffect(.degrees(-35))
                .offset(x: size * 0.06, y: -size * 0.46)

            foot(-1)
            foot(1)

            FurBall(size: size)

            arm(-1, angle: leftArm)
            arm(1, angle: rightArm)

            face.offset(y: size * 0.03)
        }
        .frame(width: size * 1.2, height: size * 1.15)
        .offset(y: floating ? -size * 0.025 : size * 0.025)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { floating = true }
        }
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.5))
                blinking = true
                try? await Task.sleep(for: .seconds(0.14))
                blinking = false
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mood.map { "Your blob, feeling \($0.title.lowercased())" } ?? "Your blob")
    }

    private func arm(_ side: CGFloat, angle: Double) -> some View {
        limb(width: size * 0.13, height: size * (pointingSide == Double(side) ? 0.4 : 0.25))
            .rotationEffect(.degrees(-Double(side) * angle), anchor: .top)
            .offset(x: side * size * 0.41, y: size * 0.14)
    }

    private func foot(_ side: CGFloat) -> some View {
        limb(width: size * 0.2, height: size * 0.17)
            .offset(x: side * size * 0.17, y: size * 0.42 - (step == Double(side) ? size * 0.07 : 0))
    }

    private func limb(width: CGFloat, height: CGFloat) -> some View {
        Capsule()
            .fill(Color.sage)
            // Darker edge so a limb still reads against the fur.
            .overlay(Capsule().stroke(.black.opacity(0.22), lineWidth: size * 0.012))
            .frame(width: width, height: height)
    }

    private var face: some View {
        VStack(spacing: size * 0.05) {
            HStack(spacing: size * 0.2) {
                eye
                eye
            }
            Mouth(curve: mouthCurve)
                .stroke(Color(white: 0.1), style: StrokeStyle(lineWidth: size * 0.025, lineCap: .round))
                .frame(width: size * 0.14, height: size * 0.07)
        }
        .overlay {
            HStack(spacing: size * 0.38) {
                cheek
                cheek
            }
        }
    }

    private var eye: some View {
        ZStack {
            if closed {
                Mouth(curve: 0.6)
                    .stroke(Color(white: 0.1), style: StrokeStyle(lineWidth: size * 0.025, lineCap: .round))
                    .frame(width: size * 0.1, height: size * 0.04)
            } else {
                Circle().fill(Color(white: 0.1))
                    .frame(width: size * 0.105, height: size * 0.105)
                Circle().fill(.white)
                    .frame(width: size * 0.035, height: size * 0.035)
                    .offset(x: size * 0.02, y: -size * 0.02)
            }
        }
        .frame(width: size * 0.12, height: size * 0.12)
    }

    private var cheek: some View {
        Ellipse()
            .fill(Color(red: 0.95, green: 0.62, blue: 0.60).opacity(0.55))
            .frame(width: size * 0.09, height: size * 0.055)
    }

    /// 1 is a big smile, -1 is a frown.
    private var mouthCurve: CGFloat {
        switch mood {
        case .happy, .excited: return 1
        case .sad: return -0.6
        case .angry: return -0.4
        case .anxious: return -0.15
        case .neutral: return 0.2
        case nil: return 0.6
        }
    }
}

private struct Mouth: Shape {
    var curve: CGFloat
    var animatableData: CGFloat {
        get { curve }
        set { curve = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY),
                          control: CGPoint(x: rect.midX, y: rect.midY + rect.height * curve))
        return path
    }
}

#Preview {
    VStack {
        BlobMascot()
        BlobMascot(mood: .sad, size: 90)
    }
}
