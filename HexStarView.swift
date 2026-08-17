import ScreenSaver
import AppKit

@objc(HexStarView)
class HexStarView: ScreenSaverView {

    private var time: Double = 0.0
    private let hexSize: CGFloat = 60.0
    private var frameCount: Int = 0

    // ── Lifecycle ───────────────────────────────────────────────────

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        animationTimeInterval = 1.0 / 60.0
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    // ── Animation ───────────────────────────────────────────────────

    override func animateOneFrame() {
        time += 1.0 / 60.0
        setNeedsDisplay(bounds)
    }

    override func draw(_ rect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let w = bounds.width
        let h = bounds.height

        // ── Trail effect: semi-transparent overlay fades previous frame ──
        // On first frame, clear fully; after that, partial fade creates trails
        if frameCount == 0 {
            ctx.setFillColor(CGColor(red: 10/255, green: 12/255, blue: 28/255, alpha: 1.0))
        } else {
            ctx.setFillColor(CGColor(red: 10/255, green: 12/255, blue: 28/255, alpha: 0.15))
        }
        ctx.fill(bounds)
        frameCount += 1

        let t = time
        let baseHue = (t * 0.04).truncatingRemainder(dividingBy: 1.0)
        let cxScreen = w / 2
        let cyScreen = h / 2
        let maxDim = sqrt(w * w + h * h)

        // Three wave sources
        let wave1r = (t * 120).truncatingRemainder(dividingBy: maxDim)
        let wave2r = (t * 80 + 300).truncatingRemainder(dividingBy: maxDim)
        let wave3r = (t * 50 + 600).truncatingRemainder(dividingBy: maxDim)

        // Breathing hex size
        let breath = sin(t * 0.25) * 0.1
        let hSize = hexSize * (1.0 + CGFloat(breath))

        // ── Draw all cells ──────────────────────────────────────
        for (_, _, cx, cy) in hexGridCenters(w: w, h: h, size: hSize) {
            let dx = cx - cxScreen
            let dy = cy - cyScreen
            let dist = sqrt(dx * dx + dy * dy)
            let angleToCtr = atan2(dy, dx)

            // Wave interference
            let w1 = exp(-pow(dist - CGFloat(wave1r), 2) / 15000)
            let w2 = exp(-pow(dist - CGFloat(wave2r), 2) / 20000)
            let w3 = exp(-pow(dist - CGFloat(wave3r), 2) / 25000)
            let wave = min(1.0, w1 + w2 + w3)

            // Per-cell hue
            let cellHue = baseHue
                + Double(dist) * 0.001
                + Double(angleToCtr) / (2 * .pi) * 0.3
                + Double(wave) * 0.15

            // Rotation: spiral + wobble
            let spiral = Double(angleToCtr) * 0.5
            let wobble = sin(Double(dist) * 0.008 + t * 0.7) * 25
            let pulseRot = sin(t * 0.4 + Double(dist) * 0.005) * 10
            let cellAngle = t * 8 + spiral * (180 / .pi) + wobble + pulseRot

            // Morph & size pulse
            let morph = (sin(t * 0.6 + Double(dist) * 0.01) + 1) / 2
            let sizePulse: CGFloat = 1.0 + 0.15 * CGFloat(sin(t * 0.8 + Double(dist) * 0.007))

            // ── Interlace pattern ────────────────────────────────
            let interlaceHue = cellHue + 0.15
            let interlaceBright = 0.5 + 0.5 * Double(wave)
            let interlaceColor = hueToColor(interlaceHue, sat: 0.7, bright: interlaceBright)
            ctx.setStrokeColor(interlaceColor)
            ctx.setLineWidth(1.0)

            for (p1, p2) in interlaceLines(cx: cx, cy: cy, size: hSize * 0.95 * sizePulse, morph: CGFloat(morph)) {
                let rp1 = rotate(p1, around: CGPoint(x: cx, y: cy), degrees: cellAngle)
                let rp2 = rotate(p2, around: CGPoint(x: cx, y: cy), degrees: cellAngle)
                ctx.move(to: rp1)
                ctx.addLine(to: rp2)
            }
            ctx.strokePath()

            // ── Rosette overlay ──────────────────────────────────
            let rosetteHue = cellHue + 0.5
            let rosetteBright = 0.3 + 0.4 * Double(wave)
            let rosetteColor = hueToColor(rosetteHue, sat: 0.6, bright: rosetteBright)
            ctx.setStrokeColor(rosetteColor)
            let rosettePhase = t * 20 + Double(dist) * 0.1

            for (p1, p2) in rosetteLines(cx: cx, cy: cy, size: hSize * 0.4 * sizePulse, petals: 6, phase: rosettePhase) {
                let rp1 = rotate(p1, around: CGPoint(x: cx, y: cy), degrees: cellAngle * 0.5)
                let rp2 = rotate(p2, around: CGPoint(x: cx, y: cy), degrees: cellAngle * 0.5)
                ctx.move(to: rp1)
                ctx.addLine(to: rp2)
            }
            ctx.strokePath()

            // ── Star of David ────────────────────────────────────
            let starBright = 0.6 + 0.4 * Double(wave)
            let starColor = hueToColor(cellHue, sat: 0.9, bright: starBright)
            ctx.setStrokeColor(starColor)
            ctx.setLineWidth(1.2)

            let starSize = hSize * (0.45 + 0.2 * CGFloat(sin(t * 0.5 + Double(dist) * 0.005))) * sizePulse
            for (p1, p2) in starOfDavidLines(cx: cx, cy: cy, size: starSize) {
                let rp1 = rotate(p1, around: CGPoint(x: cx, y: cy), degrees: cellAngle)
                let rp2 = rotate(p2, around: CGPoint(x: cx, y: cy), degrees: cellAngle)
                ctx.move(to: rp1)
                ctx.addLine(to: rp2)
            }
            ctx.strokePath()

            // ── Hex border ───────────────────────────────────────
            let borderColor = hueToColor(cellHue + 0.33, sat: 0.4, bright: 0.25 + 0.2 * Double(wave))
            ctx.setStrokeColor(borderColor)
            ctx.setLineWidth(0.8)

            let hexPts = hexCorners(cx: cx, cy: cy, size: hSize * sizePulse, offsetDeg: 30)
            let rotatedHex = hexPts.map { rotate($0, around: CGPoint(x: cx, y: cy), degrees: cellAngle) }
            if let first = rotatedHex.first {
                ctx.move(to: first)
                for pt in rotatedHex.dropFirst() { ctx.addLine(to: pt) }
                ctx.closePath()
            }
            ctx.strokePath()
        }

    }

    // ── Geometry ────────────────────────────────────────────────────

    private func hexCorner(cx: CGFloat, cy: CGFloat, size: CGFloat, i: Int, offsetDeg: CGFloat = 0) -> CGPoint {
        let angle = CGFloat(60 * i) + offsetDeg
        let rad = angle * .pi / 180
        return CGPoint(x: cx + size * cos(rad), y: cy + size * sin(rad))
    }

    private func hexCorners(cx: CGFloat, cy: CGFloat, size: CGFloat, offsetDeg: CGFloat = 0) -> [CGPoint] {
        (0..<6).map { hexCorner(cx: cx, cy: cy, size: size, i: $0, offsetDeg: offsetDeg) }
    }

    private func starOfDavidLines(cx: CGFloat, cy: CGFloat, size: CGFloat) -> [(CGPoint, CGPoint)] {
        let corners = hexCorners(cx: cx, cy: cy, size: size, offsetDeg: 30)
        let tri1 = [corners[0], corners[2], corners[4]]
        let tri2 = [corners[1], corners[3], corners[5]]
        var lines: [(CGPoint, CGPoint)] = []
        for tri in [tri1, tri2] {
            for i in 0..<3 {
                lines.append((tri[i], tri[(i + 1) % 3]))
            }
        }
        return lines
    }

    private func hexGridCenters(w: CGFloat, h: CGFloat, size: CGFloat) -> [(Int, Int, CGFloat, CGFloat)] {
        let horiz = size * 2
        let vert = size * sqrt(3)
        let cols = Int(w / (horiz * 0.75)) + 3
        let rows = Int(h / vert) + 3
        var result: [(Int, Int, CGFloat, CGFloat)] = []
        for col in -1..<cols {
            for row in -1..<rows {
                let cx = CGFloat(col) * horiz * 0.75
                let cy = CGFloat(row) * vert + CGFloat(col % 2) * vert / 2
                result.append((col, row, cx, cy))
            }
        }
        return result
    }

    private func interlaceLines(cx: CGFloat, cy: CGFloat, size: CGFloat, morph: CGFloat) -> [(CGPoint, CGPoint)] {
        let outer = hexCorners(cx: cx, cy: cy, size: size, offsetDeg: 30)
        let innerRatio: CGFloat = 0.35 + 0.3 * morph
        let inner = hexCorners(cx: cx, cy: cy, size: size * innerRatio, offsetDeg: 30)

        var midpoints: [CGPoint] = []
        for i in 0..<6 {
            let mx = (outer[i].x + outer[(i + 1) % 6].x) / 2
            let my = (outer[i].y + outer[(i + 1) % 6].y) / 2
            midpoints.append(CGPoint(x: mx, y: my))
        }

        var lines: [(CGPoint, CGPoint)] = []
        for i in 0..<6 {
            lines.append((midpoints[i], inner[i]))
            lines.append((midpoints[i], outer[i]))
            lines.append((midpoints[i], outer[(i + 1) % 6]))
            lines.append((inner[i], inner[(i + 3) % 6]))
        }
        for i in 0..<6 {
            lines.append((inner[i], inner[(i + 1) % 6]))
        }
        return lines
    }

    private func rosetteLines(cx: CGFloat, cy: CGFloat, size: CGFloat, petals: Int, phase: Double) -> [(CGPoint, CGPoint)] {
        var lines: [(CGPoint, CGPoint)] = []
        for i in 0..<petals {
            let a1 = Double(360 * i / petals) * .pi / 180 + phase * .pi / 180
            let a2 = Double(360 * ((i + 2) % petals) / petals) * .pi / 180 + phase * .pi / 180
            let p1 = CGPoint(x: cx + size * CGFloat(cos(a1)), y: cy + size * CGFloat(sin(a1)))
            let p2 = CGPoint(x: cx + size * CGFloat(cos(a2)), y: cy + size * CGFloat(sin(a2)))
            lines.append((p1, p2))
        }
        return lines
    }

    // ── Utilities ───────────────────────────────────────────────────

    private func rotate(_ point: CGPoint, around center: CGPoint, degrees: Double) -> CGPoint {
        let rad = degrees * .pi / 180
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        let cosA = cos(rad)
        let sinA = sin(rad)
        return CGPoint(
            x: center.x + CGFloat(dx * cosA - dy * sinA),
            y: center.y + CGFloat(dx * sinA + dy * cosA)
        )
    }

    private func hueToColor(_ hue: Double, sat: Double, bright: Double) -> CGColor {
        let h = hue.truncatingRemainder(dividingBy: 1.0)
        let hPositive = h < 0 ? h + 1.0 : h
        let s = max(0, min(1, sat))
        let v = max(0, min(1, bright))

        let i = Int(hPositive * 6) % 6
        let f = hPositive * 6 - Double(Int(hPositive * 6))
        let p = v * (1 - s)
        let q = v * (1 - f * s)
        let u = v * (1 - (1 - f) * s)

        let r, g, b: Double
        switch i {
        case 0: (r, g, b) = (v, u, p)
        case 1: (r, g, b) = (q, v, p)
        case 2: (r, g, b) = (p, v, u)
        case 3: (r, g, b) = (p, q, v)
        case 4: (r, g, b) = (u, p, v)
        default: (r, g, b) = (v, p, q)
        }
        return CGColor(red: r, green: g, blue: b, alpha: 1.0)
    }
}
