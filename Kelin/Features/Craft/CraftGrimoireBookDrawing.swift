import SwiftUI

/// Stitch 传艺空态中的 open grimoire SVG（viewBox 0…160）。
struct CraftGrimoireBookDrawing: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 160
            context.scaleBy(x: scale, y: scale)

            let glow = Path(ellipseIn: CGRect(x: 38, y: 60, width: 84, height: 84))
            context.fill(
                glow,
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: Color(red: 140 / 255, green: 124 / 255, blue: 255 / 255).opacity(0.45), location: 0),
                        .init(color: Color(red: 115 / 255, green: 184 / 255, blue: 212 / 255).opacity(0.2), location: 0.5),
                        .init(color: Color(red: 140 / 255, green: 124 / 255, blue: 255 / 255).opacity(0), location: 1),
                    ]),
                    center: CGPoint(x: 80, y: 102),
                    startRadius: 0,
                    endRadius: 42
                )
            )

            drawCover(context: &context, left: true)
            drawCover(context: &context, left: false)
            fillPage(context: &context, path: pageGleamLeft112(), opacity: 0.7, left: true)
            fillPage(context: &context, path: pageGleamRight112(), opacity: 0.7, left: false)
            fillPage(context: &context, path: pageGleamLeft108(), opacity: 0.9, left: true)
            fillPage(context: &context, path: pageGleamRight108(), opacity: 0.9, left: false)
            drawTopPage(context: &context, left: true)
            drawTopPage(context: &context, left: false)

            let spine = Path { path in
                path.move(to: CGPoint(x: 78, y: 92))
                path.addLine(to: CGPoint(x: 82, y: 92))
                path.addLine(to: CGPoint(x: 82, y: 124))
                path.addLine(to: CGPoint(x: 81, y: 123))
                path.addLine(to: CGPoint(x: 79, y: 123))
                path.addLine(to: CGPoint(x: 78, y: 124))
                path.closeSubpath()
            }
            context.fill(spine, with: .color(Color(red: 23 / 255, green: 19 / 255, blue: 45 / 255)))

            drawRibbon(context: &context)
            drawArcLines(context: &context, left: true)
            drawArcLines(context: &context, left: false)

            let dots: [(CGFloat, CGFloat, CGFloat, Color, Double)] = [
                (80, 86, 2.2, Color(red: 242 / 255, green: 184 / 255, blue: 107 / 255), 0.85),
                (66, 78, 1.4, Color(red: 115 / 255, green: 184 / 255, blue: 212 / 255), 0.7),
                (94, 77, 1.6, Color(red: 199 / 255, green: 191 / 255, blue: 255 / 255), 0.75),
            ]
            for dot in dots {
                let dotPath = Path(ellipseIn: CGRect(x: dot.0 - dot.2, y: dot.1 - dot.2, width: dot.2 * 2, height: dot.2 * 2))
                context.fill(dotPath, with: .color(dot.3.opacity(dot.4)))
            }

            let star = Path { path in
                path.move(to: CGPoint(x: 80, y: 72))
                path.addLine(to: CGPoint(x: 81.2, y: 75.2))
                path.addLine(to: CGPoint(x: 84.4, y: 76.4))
                path.addLine(to: CGPoint(x: 81.2, y: 77.6))
                path.addLine(to: CGPoint(x: 80, y: 80.8))
                path.addLine(to: CGPoint(x: 78.8, y: 77.6))
                path.addLine(to: CGPoint(x: 75.6, y: 76.4))
                path.addLine(to: CGPoint(x: 78.8, y: 75.2))
                path.closeSubpath()
            }
            context.fill(star, with: .color(Color.white.opacity(0.85)))
        }
        .aspectRatio(1, contentMode: .fit)
        .shadow(color: KelinColor.accent.opacity(0.7), radius: 10)
    }

    private func drawCover(context: inout GraphicsContext, left: Bool) {
        let path = left ? coverLeftPath() : coverRightPath()
        let gradient = Gradient(colors: [
            Color(red: 43 / 255, green: 36 / 255, blue: 77 / 255),
            Color(red: 24 / 255, green: 21 / 255, blue: 43 / 255),
            Color(red: 15 / 255, green: 13 / 255, blue: 28 / 255),
        ])
        context.fill(
            path,
            with: .linearGradient(
                gradient,
                startPoint: left ? CGPoint(x: 0, y: 48) : CGPoint(x: 160, y: 48),
                endPoint: left ? CGPoint(x: 160, y: 160) : CGPoint(x: 0, y: 160)
            )
        )
        context.stroke(path, with: .color(KelinColor.accent.opacity(0.4)), lineWidth: 1)
    }

    private func coverLeftPath() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 24, y: 116))
            path.addCurve(to: CGPoint(x: 79, y: 126), control1: CGPoint(x: 44, y: 114), control2: CGPoint(x: 66, y: 119))
            path.addLine(to: CGPoint(x: 79, y: 104))
            path.addCurve(to: CGPoint(x: 24, y: 94), control1: CGPoint(x: 66, y: 97), control2: CGPoint(x: 44, y: 92))
            path.closeSubpath()
        }
    }

    private func coverRightPath() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 136, y: 116))
            path.addCurve(to: CGPoint(x: 81, y: 126), control1: CGPoint(x: 116, y: 114), control2: CGPoint(x: 94, y: 119))
            path.addLine(to: CGPoint(x: 81, y: 104))
            path.addCurve(to: CGPoint(x: 136, y: 94), control1: CGPoint(x: 94, y: 97), control2: CGPoint(x: 116, y: 92))
            path.closeSubpath()
        }
    }

    private func fillPage(context: inout GraphicsContext, path: Path, opacity: Double, left: Bool) {
        let colors = [
            Color(red: 50 / 255, green: 59 / 255, blue: 82 / 255).opacity(opacity),
            Color(red: 32 / 255, green: 38 / 255, blue: 56 / 255).opacity(opacity),
            Color(red: 22 / 255, green: 26 / 255, blue: 38 / 255).opacity(opacity),
        ]
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: colors),
                startPoint: left ? .zero : CGPoint(x: 160, y: 0),
                endPoint: left ? CGPoint(x: 160, y: 160) : .zero
            )
        )
    }

    private func pageGleamLeft112() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 27, y: 112))
            path.addCurve(to: CGPoint(x: 78, y: 122), control1: CGPoint(x: 46, y: 110), control2: CGPoint(x: 66, y: 115))
            path.addLine(to: CGPoint(x: 78, y: 101))
            path.addCurve(to: CGPoint(x: 27, y: 91), control1: CGPoint(x: 66, y: 94), control2: CGPoint(x: 46, y: 89))
            path.closeSubpath()
        }
    }

    private func pageGleamRight112() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 133, y: 112))
            path.addCurve(to: CGPoint(x: 82, y: 122), control1: CGPoint(x: 114, y: 110), control2: CGPoint(x: 94, y: 115))
            path.addLine(to: CGPoint(x: 82, y: 101))
            path.addCurve(to: CGPoint(x: 133, y: 91), control1: CGPoint(x: 94, y: 94), control2: CGPoint(x: 114, y: 89))
            path.closeSubpath()
        }
    }

    private func pageGleamLeft108() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 30, y: 108))
            path.addCurve(to: CGPoint(x: 78, y: 118), control1: CGPoint(x: 50, y: 106), control2: CGPoint(x: 67, y: 111))
            path.addLine(to: CGPoint(x: 78, y: 97))
            path.addCurve(to: CGPoint(x: 30, y: 87), control1: CGPoint(x: 67, y: 90), control2: CGPoint(x: 50, y: 85))
            path.closeSubpath()
        }
    }

    private func pageGleamRight108() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 130, y: 108))
            path.addCurve(to: CGPoint(x: 82, y: 118), control1: CGPoint(x: 110, y: 106), control2: CGPoint(x: 93, y: 111))
            path.addLine(to: CGPoint(x: 82, y: 97))
            path.addCurve(to: CGPoint(x: 130, y: 87), control1: CGPoint(x: 93, y: 90), control2: CGPoint(x: 110, y: 85))
            path.closeSubpath()
        }
    }

    private func drawTopPage(context: inout GraphicsContext, left: Bool) {
        let path = left ? topPageLeftPath() : topPageRightPath()
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 67 / 255, green: 65 / 255, blue: 104 / 255),
                    Color(red: 40 / 255, green: 36 / 255, blue: 66 / 255),
                    Color(red: 28 / 255, green: 25 / 255, blue: 50 / 255),
                ]),
                startPoint: left ? CGPoint(x: 16, y: 16) : CGPoint(x: 144, y: 16),
                endPoint: left ? CGPoint(x: 144, y: 144) : CGPoint(x: 16, y: 144)
            )
        )
        context.stroke(path, with: .color(Color(red: 199 / 255, green: 191 / 255, blue: 255 / 255).opacity(0.35)), lineWidth: 0.8)
    }

    private func topPageLeftPath() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 33, y: 104))
            path.addCurve(to: CGPoint(x: 79, y: 113), control1: CGPoint(x: 52, y: 101), control2: CGPoint(x: 70, y: 106))
            path.addLine(to: CGPoint(x: 79, y: 91))
            path.addCurve(to: CGPoint(x: 33, y: 82), control1: CGPoint(x: 70, y: 84), control2: CGPoint(x: 52, y: 79))
            path.closeSubpath()
        }
    }

    private func topPageRightPath() -> Path {
        Path { path in
            path.move(to: CGPoint(x: 127, y: 104))
            path.addCurve(to: CGPoint(x: 81, y: 113), control1: CGPoint(x: 108, y: 101), control2: CGPoint(x: 90, y: 106))
            path.addLine(to: CGPoint(x: 81, y: 91))
            path.addCurve(to: CGPoint(x: 127, y: 82), control1: CGPoint(x: 90, y: 84), control2: CGPoint(x: 108, y: 79))
            path.closeSubpath()
        }
    }

    private func drawRibbon(context: inout GraphicsContext) {
        let ribbon = Path { path in
            path.move(to: CGPoint(x: 80, y: 89))
            path.addLine(to: CGPoint(x: 80, y: 134))
            path.addCurve(to: CGPoint(x: 76, y: 137), control1: CGPoint(x: 80, y: 136), control2: CGPoint(x: 78, y: 138))
            path.addLine(to: CGPoint(x: 73, y: 135))
            path.addLine(to: CGPoint(x: 70, y: 137))
            path.addCurve(to: CGPoint(x: 68, y: 135), control1: CGPoint(x: 69, y: 137), control2: CGPoint(x: 68, y: 136))
            path.addLine(to: CGPoint(x: 70, y: 100))
            path.closeSubpath()
        }
        context.fill(
            ribbon,
            with: .linearGradient(
                Gradient(colors: [
                    Color(red: 199 / 255, green: 191 / 255, blue: 255 / 255),
                    KelinColor.accent,
                    Color(red: 98 / 255, green: 83 / 255, blue: 205 / 255),
                ]),
                startPoint: CGPoint(x: 80, y: 89),
                endPoint: CGPoint(x: 80, y: 137)
            )
        )
        context.stroke(ribbon, with: .color(Color(red: 229 / 255, green: 222 / 255, blue: 255 / 255).opacity(0.6)), lineWidth: 0.6)
    }

    private func drawArcLines(context: inout GraphicsContext, left: Bool) {
        let specs: [(CGFloat, CGFloat, CGFloat, CGFloat, Double)] = left
            ? [(42, 89, 71, 93, 0.4), (44, 94, 71, 98, 0.28), (47, 99, 71, 103, 0.2)]
            : [(118, 89, 89, 93, 0.4), (116, 94, 89, 98, 0.28), (113, 99, 89, 103, 0.2)]

        for spec in specs {
            var line = Path()
            line.move(to: CGPoint(x: spec.0, y: spec.1))
            line.addQuadCurve(to: CGPoint(x: spec.2, y: spec.3), control: CGPoint(x: (spec.0 + spec.2) / 2, y: spec.1 - 4))
            context.stroke(
                line,
                with: .color(KelinColor.accent.opacity(spec.4)),
                style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [1, 4])
            )
        }
    }
}
