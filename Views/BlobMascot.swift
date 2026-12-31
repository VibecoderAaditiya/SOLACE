import SwiftUI

/// Body, arms and feet drawn as one soft gooey shape.
private struct Silhouette: View, Animatable {
    var leftArm: Double
    var rightArm: Double
    var leftLift: Double
    var rightLift: Double
    let size: CGFloat
    let stretchLeft: Bool
    let stretchRight: Bool

    var animatableData: AnimatablePair<AnimatablePair<Double, Double>, AnimatablePair<Double, Double>> {
        get { .init(.init(leftArm, rightArm), .init(leftLift, rightLift)) }
        set {
            leftArm = newValue.first.first
            rightArm = newValue.first.second
            leftLift = newValue.second.first
            rightLift = newValue.second.second
        }
    }

    var body: some View {
        Canvas { context, canvas in
            // Blur then threshold melts overlapping parts into each other.
            context.addFilter(.alphaThreshold(min: 0.5, color: .black))
            context.addFilter(.blur(radius: size * 0.028))
            context.drawLayer { layer in
                func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                    let rect = CGRect(x: canvas.width / 2 + size * (x - w / 2),
                                      y: canvas.height / 2 + size * (y - h / 2),
                                      width: size * w, height: size * h)
                    layer.fill(Path(ellipseIn: rect), with: .color(.black))
                }
                func arm(_ side: CGFloat, _ degrees: Double, _ length: CGFloat) {
                    let angle = degrees * .pi / 180
                    for i in 0..<12 {
                        let t = CGFloat(i) / 11
                        let width = 0.17 * (1 - 0.12 * t)
                        oval(side * (0.34 + CGFloat(sin(angle)) * length * t),
                             0.08 + CGFloat(cos(angle)) * length * t, width, width)
                    }
                }
                oval(0, 0.06, 0.84, 0.70)
                oval(0, -0.07, 0.66, 0.66)
                arm(-1, leftArm, stretchLeft ? 0.28 : 0.17)
                arm(1, rightArm, stretchRight ? 0.28 : 0.17)
                oval(-0.17, 0.38 - CGFloat(leftLift), 0.24, 0.18)
                oval(0.17, 0.38 - CGFloat(rightLift), 0.24, 0.18)
            }
        }
        .frame(width: size * 1.4, height: size * 1.4)
    }
}

/// The Solace mascot. Its face, leaves and glow follow the mood you pick.
struct BlobMascot: View {
    var mood: Mood? = nil
    var size: CGFloat = 140
    var eyesClosed = false
    // Arm angles in degrees from hanging down; positive raises the arm outwards.
    var leftArm = 50.0
    var rightArm = 50.0
    /// -1 or 1 lifts one foot while walking, 0 stands.
    var step = 0.0
    /// -1 or 1 stretches that arm to point, 0 neither.
    var pointingSide = 0.0
    /// Where the eyes are turned, -1...1 on each axis. Zero looks at the user.
    var look = CGSize.zero

    @State private var blinking = false
    @State private var breathing = false
    @State private var glance: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let ink = Color(red: 0.13, green: 0.19, blue: 0.16)
    private var closed: Bool { eyesClosed || blinking }

    var body: some View {
        ZStack {
            glow
                .frame(width: size * 1.4, height: size * 1.4)
                .mask { silhouette }
                .blur(radius: size * 0.09)
                .opacity(0.7)

            LinearGradient(colors: [Color(red: 0.70, green: 0.87, blue: 0.77),
                                    Color(red: 0.34, green: 0.55, blue: 0.44)],
                           startPoint: .top, endPoint: .bottom)
                .frame(width: size * 1.4, height: size * 1.4)
                .overlay {
                    // Shine on the head and a pale tummy.
                    Ellipse().fill(.white.opacity(0.6))
                        .frame(width: size * 0.34, height: size * 0.22)
                        .blur(radius: size * 0.06)
                        .offset(x: -size * 0.13, y: -size * 0.22)
                    Ellipse().fill(.white.opacity(0.4))
                        .frame(width: size * 0.48, height: size * 0.32)
                        .blur(radius: size * 0.06)
                        .offset(y: size * 0.2)
                }
                .mask { silhouette }

            leaves
            face
                .offset(x: size * 0.035 * look.width, y: size * 0.045 * look.height)
                .animation(.easeInOut(duration: 0.35), value: look)
        }
        .frame(width: size * 1.2, height: size * 1.15)
        .scaleEffect(x: breathing ? 1.02 : 1, y: breathing ? 0.975 : 1, anchor: .bottom)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) { breathing = true }
        }
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3.2))
                blinking = true
                try? await Task.sleep(for: .seconds(0.13))
                blinking = false
                // Now and then it looks around.
                withAnimation(.easeInOut(duration: 0.3)) { glance = [-0.025, 0, 0, 0.025].randomElement()! }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mood.map { "Your blob, feeling \($0.title.lowercased())" } ?? "Your blob")
    }

    private var silhouette: Silhouette {
        Silhouette(leftArm: leftArm, rightArm: rightArm,
                   leftLift: step < 0 ? 0.07 : 0, rightLift: step > 0 ? 0.07 : 0,
                   size: size, stretchLeft: pointingSide < 0, stretchRight: pointingSide > 0)
    }

    private var glow: Color {
        mood?.color ?? Color(red: 0.45, green: 0.80, blue: 0.60)
    }

    private var leaves: some View {
        let droop = mood == .sad ? 40.0 : 0
        return ZStack {
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.18))
                .foregroundStyle(Color.sage)
                .rotationEffect(.degrees(droop - 10), anchor: .bottomLeading)
                .offset(x: size * 0.07, y: -size * 0.47)
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.12))
                .foregroundStyle(Color(red: 0.48, green: 0.69, blue: 0.55))
                .scaleEffect(x: -1)
                .rotationEffect(.degrees(10 - droop), anchor: .bottomTrailing)
                .offset(x: -size * 0.05, y: -size * 0.43)
        }
    }

    private var face: some View {
        ZStack {
            ForEach([-1.0, 1.0], id: \.self) { side in
                eye(side)
                    .offset(x: size * 0.14 * side, y: -size * 0.02)
                Ellipse()
                    .fill(Color(red: 1.0, green: 0.52, blue: 0.58).opacity(0.7))
                    .frame(width: size * 0.13, height: size * 0.075)
                    .blur(radius: size * 0.014)
                    .offset(x: size * 0.245 * side, y: size * 0.085)
                if mood == .angry || mood == .anxious {
                    Capsule().fill(ink)
                        .frame(width: size * 0.1, height: size * 0.018)
                        .rotationEffect(.degrees((mood == .angry ? -18 : 18) * side))
                        .offset(x: size * 0.14 * side, y: -size * 0.13)
                }
            }
            if mood == .sad {
                Image(systemName: "drop.fill")
                    .font(.system(size: size * 0.08))
                    .foregroundStyle(Color(red: 0.45, green: 0.72, blue: 1))
                    .offset(x: -size * 0.19, y: size * 0.09)
            }
            Mouth(curve: mouthCurve)
                .stroke(ink, style: StrokeStyle(lineWidth: size * 0.022, lineCap: .round))
                .frame(width: size * 0.09, height: size * 0.055)
                .offset(y: size * 0.09)
        }
    }

    @ViewBuilder
    private func eye(_ side: Double) -> some View {
        if closed || mood == .happy {
            // Sleeping eyes curve down, happy eyes curve up.
            Mouth(curve: closed ? 0.7 : -0.9)
                .stroke(ink, style: StrokeStyle(lineWidth: size * 0.025, lineCap: .round))
                .frame(width: size * 0.11, height: size * 0.06)
        } else {
            let grow = mood == .excited ? 1.15 : 1.0
            ZStack {
                Ellipse().fill(ink)
                    .frame(width: size * 0.115, height: size * 0.14)
                Circle().fill(.white)
                    .frame(width: size * 0.05)
                    .offset(x: size * 0.022, y: -size * 0.03)
                Circle().fill(.white)
                    .frame(width: size * 0.022)
                    .offset(x: -size * 0.022, y: size * 0.035)
            }
            .scaleEffect(grow)
            .offset(x: size * (glance + 0.02 * look.width), y: size * 0.02 * look.height)
        }
    }

    /// 1 is a big smile, -1 is a frown.
    private var mouthCurve: CGFloat {
        switch mood {
        case .happy, .excited: return 1.2
        case .sad: return -0.7
        case .angry: return -0.5
        case .anxious: return -0.2
        case .neutral: return 0.4
        case nil: return 0.8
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
