import SwiftUI

struct AreaLayoutView: View {
    let navigation: NavigationHint
    let zoneTitle: String

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Text("Croqui da Área (⌥L)").font(.system(size: 10, weight: .semibold))
                Text(navigation.layoutPattern ?? "auto")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .padding(.top, 6)

            canvas
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 6)

            legend
                .padding(.bottom, 5)
        }
        .frame(height: 148)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .windowBackgroundColor).opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private var canvas: some View {
        Canvas { ctx, size in
            drawGrid(&ctx, size)
            drawContour(&ctx, size)
            drawPath(&ctx, size)
            drawMarkers(&ctx, size)
        }
    }

    private var legend: some View {
        HStack(spacing: 10) {
            legendDot(.cyan, "Entrada")
            legendDot(.green, "Saída")
            legendDot(.blue, "WP")
            legendDot(.red, "Boss")
            legendDot(.yellow, "Bônus")
        }
        .font(.system(size: 8, weight: .medium))
        .foregroundStyle(.secondary)
    }

    private func legendDot(_ c: Color, _ label: String) -> some View {
        HStack(spacing: 3) {
            Circle().fill(c).frame(width: 6, height: 6)
            Text(label)
        }
    }

    private func drawGrid(_ ctx: inout GraphicsContext, _ s: CGSize) {
        let step: CGFloat = 20
        var path = Path()
        for x in stride(from: 0, through: s.width, by: step) {
            path.move(to: .init(x: x, y: 0)); path.addLine(to: .init(x: x, y: s.height))
        }
        for y in stride(from: 0, through: s.height, by: step) {
            path.move(to: .init(x: 0, y: y)); path.addLine(to: .init(x: s.width, y: y))
        }
        ctx.stroke(path, with: .color(.white.opacity(0.05)), lineWidth: 0.5)
    }

    private func drawContour(_ ctx: inout GraphicsContext, _ s: CGSize) {
        let inset: CGFloat = 10
        let rect = CGRect(origin: .zero, size: s).insetBy(dx: inset, dy: inset)
        let path = Path(roundedRect: rect, cornerRadius: 6)
        ctx.stroke(path, with: .color(.white.opacity(0.15)), lineWidth: 1)
    }

    private func drawPath(_ ctx: inout GraphicsContext, _ s: CGSize) {
        let p = navigation.layoutPattern ?? ""
        let inset: CGFloat = 10
        let r = CGRect(origin: .zero, size: s).insetBy(dx: inset, dy: inset)
        var path = Path()

        switch p {
        case "u_shape":
            path.move(to: .init(x: r.minX + 20, y: r.minY))
            path.addLine(to: .init(x: r.minX + 20, y: r.maxY - 20))
            path.addLine(to: .init(x: r.maxX - 20, y: r.maxY - 20))
            path.addLine(to: .init(x: r.maxX - 20, y: r.minY))
        case "diagonal_ne":
            path.move(to: .init(x: r.minX, y: r.maxY))
            path.addLine(to: .init(x: r.maxX, y: r.minY))
        case "outer_ring":
            path.addEllipse(in: r.insetBy(dx: 12, dy: 12))
        case "river_follow":
            path.move(to: .init(x: r.minX, y: r.midY))
            path.addCurve(to: .init(x: r.maxX, y: r.midY),
                          control1: .init(x: r.midX - 30, y: r.minY + 10),
                          control2: .init(x: r.midX + 30, y: r.maxY - 10))
        case "grid_city":
            for i in 1..<3 {
                let x = r.minX + r.width * CGFloat(i) / 3
                path.move(to: .init(x: x, y: r.minY)); path.addLine(to: .init(x: x, y: r.maxY))
            }
            for i in 1..<3 {
                let y = r.minY + r.height * CGFloat(i) / 3
                path.move(to: .init(x: r.minX, y: y)); path.addLine(to: .init(x: r.maxX, y: y))
            }
        case "corridor_boss":
            path.move(to: .init(x: r.minX, y: r.midY))
            path.addLine(to: .init(x: r.maxX, y: r.midY))
        default:
            path.move(to: .init(x: r.minX, y: r.maxY))
            path.addLine(to: .init(x: r.maxX, y: r.minY))
        }
        ctx.stroke(path, with: .color(.white.opacity(0.35)), style: .init(lineWidth: 1.5, dash: [5, 4]))
    }

    private func drawMarkers(_ ctx: inout GraphicsContext, _ s: CGSize) {
        for m in navigation.layoutMarkers ?? [] {
            let pt = CGPoint(x: m.x * s.width, y: m.y * s.height)
            let color: Color = switch m.type {
            case "entrance": .cyan
            case "exit": .green
            case "boss": .red
            case "waypoint": .blue
            case "reward": .yellow
            default: .gray
            }
            let dot = Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8))
            ctx.fill(dot, with: .color(color))
            ctx.stroke(dot, with: .color(.white.opacity(0.6)), lineWidth: 0.5)

            let label = switch m.type {
            case "entrance": "E"
            case "exit": "S"
            case "boss": "B"
            case "waypoint": "W"
            case "reward": "R"
            default: "?"
            }
            let text = Text(label).font(.system(size: 7, weight: .bold)).foregroundColor(color)
            ctx.draw(text, at: .init(x: pt.x, y: pt.y - 10))
        }
    }
}
