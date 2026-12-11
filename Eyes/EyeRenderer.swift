import AppKit

/// Draws one frame of a style into a context that is already scaled to design units.
struct EyeRenderer {
    let ctx: CGContext
    let style: EyeStyle
    let eyes: [EyeSpec]
    let offsets: [CGPoint]
    /// 0 = open, 1 = closed.
    let blink: CGFloat
    let dilation: CGFloat

    init(ctx: CGContext, gaze: Gaze, blink: CGFloat) {
        self.ctx = ctx
        style = gaze.style
        eyes = gaze.eyes
        offsets = gaze.offsets
        self.blink = blink
        dilation = gaze.dilation
    }

    func draw() {
        if style == .robot { drawVisor() }
        for (i, eye) in eyes.enumerated() {
            let pupil = CGPoint(x: eye.center.x + offsets[i].x, y: eye.center.y + offsets[i].y)
            // Outer corners point up: the left eye turns clockwise, the right one the other way.
            let side: CGFloat = eye.center.x < style.canvas.width / 2 ? -1 : 1
            switch style {
            case .classic: drawClassic(eye, pupil)
            case .cartoon: drawCartoon(eye, pupil)
            case .googly: drawGoogly(eye, pupil)
            case .human: drawHuman(eye, pupil, side)
            case .cat: drawCat(eye, pupil, side)
            case .dragon: drawDragon(eye, pupil, side)
            case .robot: drawRobot(eye, pupil)
            case .cyclops: drawCyclops(eye, pupil)
            case .spider: drawSpider(eye, pupil)
            }
        }
    }

    // MARK: - Styles

    private func drawClassic(_ eye: EyeSpec, _ pupil: CGPoint) {
        let outline = ellipse(eye.center, eye.radii.width - 3.5, eye.radii.height - 3.5)
        fill(outline, 0xFFFFFF)
        stroke(outline, 0x000000, 7)
        fill(ellipse(pupil, 8, 11), 0x000000)
    }

    private func drawCartoon(_ eye: EyeSpec, _ pupil: CGPoint) {
        let white = ellipse(eye.center, eye.radii.width, eye.radii.height)
        clipped(white) {
            radial(eye.center, eye.radii.height * 1.1, [0xFFFFFF, 0xFFFFFF, 0xD5E2EE])
            radial(pupil, 15, [0x6FD3FF, 0x1F8FE0, 0x0F5FB0], clip: ellipse(pupil, 15, 15))
            fill(ellipse(pupil, 8 + dilation * 2, 8 + dilation * 2), 0x10131A)
            fill(ellipse(CGPoint(x: pupil.x - 5, y: pupil.y + 6), 4, 4), 0xFFFFFF)
            fill(ellipse(CGPoint(x: pupil.x + 5, y: pupil.y - 6), 2, 2), 0xFFFFFF, 0.8)
            lid(eye, color: 0xFFC94D, rest: 0)
        }
        stroke(white, 0x10131A, 3.5)
    }

    private func drawGoogly(_ eye: EyeSpec, _ pupil: CGPoint) {
        let r = eye.radii.width
        let rim = ellipse(eye.center, r, r)
        radial(eye.center, r, [0xFFFFFF, 0xFFFFFF, 0xE3E6EA], clip: rim)
        fill(ellipse(pupil, 24, 24), 0x0B0B0D)
        // Plastic dome on top of the loose pupil.
        clipped(rim) {
            let shine = ellipse(CGPoint(x: eye.center.x - r * 0.32, y: eye.center.y + r * 0.45), r * 0.34, r * 0.2)
            fill(shine, 0xFFFFFF, 0.55)
        }
        stroke(ellipse(eye.center, r - 1, r - 1), 0x9AA1AB, 2)
    }

    private func drawHuman(_ eye: EyeSpec, _ pupil: CGPoint, _ side: CGFloat) {
        let opening = almond(eye, tilt: side * 0.05)
        clipped(opening.path) {
            radial(eye.center, eye.radii.width, [0xFFFFFF, 0xF7F1EE, 0xE2C9C2])
            iris(pupil, radius: 22, colors: [0xC79A55, 0x7B8F4E, 0x3F6A58, 0x1E3A35], fibers: 70)
            let r = 7.5 + dilation * 4
            fill(ellipse(pupil, r, r), 0x050505)
            fill(ellipse(CGPoint(x: pupil.x - 7, y: pupil.y + 7), 4, 3.2), 0xFFFFFF, 0.9)
            // The upper lid throws a soft shadow on the eyeball.
            stroke(opening.upper, 0x2A1410, 9, 0.18)
        }
        stroke(opening.lower, 0xB98A78, 1.8)
        stroke(opening.upper, 0x2A1A14, 4)
    }

    private func drawCat(_ eye: EyeSpec, _ pupil: CGPoint, _ side: CGFloat) {
        let opening = almond(eye, tilt: side * 0.22)
        clipped(opening.path) {
            fill(opening.path, 0x5E8F1E)
            iris(pupil, radius: 44, colors: [0xF3F06A, 0xB9DB3C, 0x6FAE2B, 0x2F6415], fibers: 60)
            fill(slit(pupil, width: 4 + dilation * 15, height: 28), 0x070A05)
            fill(ellipse(CGPoint(x: pupil.x - 12, y: pupil.y + 13), 5, 4), 0xFFFFFF, 0.9)
            stroke(opening.upper, 0x0B1204, 10, 0.25)
        }
        stroke(opening.path, 0x14160F, 5)
    }

    private func drawDragon(_ eye: EyeSpec, _ pupil: CGPoint, _ side: CGFloat) {
        let tilt = side * 0.3
        var socket = eye
        socket.radii = CGSize(width: eye.radii.width * 1.22, height: eye.radii.height * 1.5)
        let skin = almond(socket, tilt: tilt, blink: 0)
        radial(eye.center, socket.radii.width, [0x8E2A1A, 0x5A160F, 0x2A0A08], clip: skin.path)
        clipped(skin.path) { scales(around: eye.center, radius: socket.radii.width) }
        stroke(skin.path, 0x1C0605, 2.5)

        let opening = almond(eye, tilt: tilt)
        clipped(opening.path) {
            fill(opening.path, 0x9C2A06)
            iris(pupil, radius: 42, colors: [0xFFF27A, 0xFFB01F, 0xE8560C, 0x7E1604], fibers: 80)
            fill(slit(pupil, width: 3 + dilation * 8, height: 25), 0x120302)
            fill(ellipse(CGPoint(x: pupil.x - 10, y: pupil.y + 9), 4, 3), 0xFFFFFF, 0.85)
            stroke(opening.upper, 0x1C0605, 12, 0.35)
        }
        stroke(opening.path, 0x1C0605, 4)
    }

    private func drawVisor() {
        let bounds = CGRect(origin: .zero, size: style.canvas).insetBy(dx: 3, dy: 3)
        let shell = CGPath(roundedRect: bounds, cornerWidth: 30, cornerHeight: 30, transform: nil)
        fill(shell, 0xC9D0D8)
        stroke(shell, 0x7C8692, 2)
        let screen = CGPath(roundedRect: bounds.insetBy(dx: 7, dy: 7), cornerWidth: 24, cornerHeight: 24, transform: nil)
        fill(screen, 0x0A1016)
    }

    private func drawRobot(_ eye: EyeSpec, _ pupil: CGPoint) {
        let height = max(eye.radii.height * 2 * (1 - blink), 3)
        let box = CGRect(x: pupil.x - eye.radii.width, y: pupil.y - height / 2,
                         width: eye.radii.width * 2, height: height)
        let corner = min(8, height / 2)
        let led = CGPath(roundedRect: box, cornerWidth: corner, cornerHeight: corner, transform: nil)
        ctx.saveGState()
        // Shadow blur ignores the context scale, so convert it from design units.
        let scale = abs(ctx.userSpaceToDeviceSpaceTransform.a)
        ctx.setShadow(offset: .zero, blur: 9 * scale, color: color(0x27E6FF, 0.9))
        fill(led, 0x35E4FF)
        ctx.restoreGState()
        clipped(led) {
            var y = box.minY
            while y < box.maxY {
                fill(CGPath(rect: CGRect(x: box.minX, y: y, width: box.width, height: 1.2), transform: nil), 0x0A1016, 0.35)
                y += 4
            }
        }
    }

    private func drawCyclops(_ eye: EyeSpec, _ pupil: CGPoint) {
        let ball = ellipse(eye.center, eye.radii.width, eye.radii.height)
        clipped(ball) {
            radial(eye.center, eye.radii.width, [0xFFFFFF, 0xFBF6E6, 0xD9C8A4])
            iris(pupil, radius: 23, colors: [0xE7A6FF, 0xA552E0, 0x6A22B0, 0x35105F], fibers: 60)
            let r = 9 + dilation * 4
            fill(ellipse(pupil, r, r), 0x0B0510)
            fill(ellipse(CGPoint(x: pupil.x - 8, y: pupil.y + 9), 5, 4), 0xFFFFFF, 0.95)
            lid(eye, color: 0x6DBB4A, rest: 0.2)
        }
        stroke(ball, 0x2F6B22, 5)
    }

    private func drawSpider(_ eye: EyeSpec, _ pupil: CGPoint) {
        let r = eye.radii.width
        let ball = ellipse(eye.center, r, r)
        clipped(ball) {
            radial(eye.center, r, [0x3A3340, 0x17131C, 0x060508])
            radial(pupil, r * 0.6, [0xFF5A3C, 0xC4140C, 0x4A0505], clip: ellipse(pupil, r * 0.42, r * 0.42))
            fill(ellipse(pupil, r * 0.16, r * 0.16), 0x120000)
            let shine = CGPoint(x: eye.center.x - r * 0.4, y: eye.center.y + r * 0.5)
            fill(ellipse(shine, r * 0.2, r * 0.14), 0xFFFFFF, 0.8)
        }
        stroke(ball, 0x6B6275, 1.2)
    }

    // MARK: - Parts

    /// An eye opening with two lids. Blinking lowers the upper lid onto the lower one.
    private func almond(_ eye: EyeSpec, tilt: CGFloat, blink override: CGFloat? = nil)
        -> (path: CGPath, upper: CGPath, lower: CGPath) {
        let closed = override ?? blink
        let w = eye.radii.width
        // A cubic curve peaks at 3/4 of its control height.
        let h = eye.radii.height * 4 / 3
        let low = -h * 0.85
        let top = h + (low - h) * closed
        let transform = CGAffineTransform(translationX: eye.center.x, y: eye.center.y).rotated(by: tilt)

        let path = CGMutablePath(), upper = CGMutablePath(), lower = CGMutablePath()
        for p in [path, upper] {
            p.move(to: CGPoint(x: -w, y: 0), transform: transform)
            p.addCurve(to: CGPoint(x: w, y: 0), control1: CGPoint(x: -w * 0.45, y: top),
                       control2: CGPoint(x: w * 0.45, y: top), transform: transform)
        }
        lower.move(to: CGPoint(x: w, y: 0), transform: transform)
        for p in [path, lower] {
            p.addCurve(to: CGPoint(x: -w, y: 0), control1: CGPoint(x: w * 0.45, y: low),
                       control2: CGPoint(x: -w * 0.45, y: low), transform: transform)
        }
        path.closeSubpath()
        return (path, upper, lower)
    }

    /// A coloured lid that slides down over a round eye. Call it inside the eye's clip.
    private func lid(_ eye: EyeSpec, color hex: UInt32, rest: CGFloat) {
        let closed = rest + (1 - rest) * blink
        guard closed > 0 else { return }
        let w = eye.radii.width + 4, h = eye.radii.height + 4
        let edge = eye.center.y + h - 2 * h * closed
        // The edge bulges up while open and down when closed, so it wraps the ball.
        let bulge = h * 0.5 * (0.5 - closed)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: eye.center.x - w, y: eye.center.y + h))
        path.addLine(to: CGPoint(x: eye.center.x - w, y: edge))
        path.addQuadCurve(to: CGPoint(x: eye.center.x + w, y: edge),
                          control: CGPoint(x: eye.center.x, y: edge + bulge))
        path.addLine(to: CGPoint(x: eye.center.x + w, y: eye.center.y + h))
        path.closeSubpath()
        fill(path, hex)
        stroke(path, 0x10131A, 2.5, 0.8)
    }

    private func iris(_ c: CGPoint, radius: CGFloat, colors: [UInt32], fibers: Int) {
        let disc = ellipse(c, radius, radius)
        radial(c, radius, colors, clip: disc)
        let lines = CGMutablePath()
        for i in 0..<fibers {
            let angle = CGFloat(i) / CGFloat(fibers) * 2 * .pi
            // Fixed pseudo-random lengths, so the pattern does not flicker between frames.
            let jitter = CGFloat((i * 37) % 11) / 11
            let inner = radius * (0.3 + 0.2 * jitter), outer = radius * (0.75 + 0.2 * (1 - jitter))
            lines.move(to: CGPoint(x: c.x + cos(angle) * inner, y: c.y + sin(angle) * inner))
            lines.addLine(to: CGPoint(x: c.x + cos(angle + 0.04) * outer, y: c.y + sin(angle + 0.04) * outer))
        }
        stroke(lines, 0xFFFFFF, 0.7, 0.22)
        stroke(disc, colors.last ?? 0, 2, 0.8)
    }

    private func slit(_ c: CGPoint, width: CGFloat, height: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: c.x, y: c.y + height))
        // A quadratic curve peaks at half of its control offset.
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y - height), control: CGPoint(x: c.x + width, y: c.y))
        path.addQuadCurve(to: CGPoint(x: c.x, y: c.y + height), control: CGPoint(x: c.x - width, y: c.y))
        path.closeSubpath()
        return path
    }

    private func scales(around c: CGPoint, radius: CGFloat) {
        let path = CGMutablePath()
        let size: CGFloat = 8
        var row = 0
        var y = c.y - radius
        while y < c.y + radius {
            var x = c.x - radius + (row.isMultiple(of: 2) ? 0 : size / 2)
            while x < c.x + radius {
                path.move(to: CGPoint(x: x, y: y))
                path.addQuadCurve(to: CGPoint(x: x + size, y: y), control: CGPoint(x: x + size / 2, y: y - size))
                x += size
            }
            y += size * 0.55
            row += 1
        }
        stroke(path, 0x1C0605, 1, 0.55)
    }

    // MARK: - Core Graphics helpers

    private func ellipse(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    private func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    private func fill(_ path: CGPath, _ hex: UInt32, _ alpha: CGFloat = 1) {
        ctx.setFillColor(color(hex, alpha))
        ctx.addPath(path)
        ctx.fillPath()
    }

    private func stroke(_ path: CGPath, _ hex: UInt32, _ width: CGFloat, _ alpha: CGFloat = 1) {
        ctx.setStrokeColor(color(hex, alpha))
        ctx.setLineWidth(width)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
    }

    private func clipped(_ path: CGPath, _ body: () -> Void) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        body()
        ctx.restoreGState()
    }

    /// Evenly spaced radial gradient from the center out.
    private func radial(_ c: CGPoint, _ radius: CGFloat, _ colors: [UInt32], clip: CGPath? = nil) {
        guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                                        colors: colors.map { color($0) } as CFArray, locations: nil) else { return }
        ctx.saveGState()
        if let clip {
            ctx.addPath(clip)
            ctx.clip()
        }
        ctx.drawRadialGradient(gradient, startCenter: c, startRadius: 0, endCenter: c, endRadius: radius,
                               options: .drawsAfterEndLocation)
        ctx.restoreGState()
    }
}

extension EyeStyle {
    /// Small preview for the menu.
    func thumbnail(height: CGFloat) -> NSImage {
        let scale = height / 100
        let size = CGSize(width: canvas.width * scale, height: canvas.height * scale)
        return NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.scaleBy(x: scale, y: scale)
            EyeRenderer(ctx: ctx, gaze: Gaze(style: self), blink: 0).draw()
            return true
        }
    }
}
