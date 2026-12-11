import CoreGraphics

/// Where every pupil is and how it moves toward the cursor. All values in design units.
struct Gaze {
    let style: EyeStyle
    let eyes: [EyeSpec]
    private(set) var offsets: [CGPoint]
    private var velocities: [CGPoint]
    /// 0 = cursor far away, 1 = cursor close. Widens the pupils.
    private(set) var dilation: CGFloat = 0

    init(style: EyeStyle) {
        self.style = style
        eyes = style.eyes
        offsets = Array(repeating: .zero, count: eyes.count)
        velocities = offsets
    }

    /// The pupil sits under the cursor if it can reach it, otherwise on the edge of
    /// its travel ellipse in the direction of the cursor (same rule as xeyes).
    static func target(for eye: EyeSpec, cursor: CGPoint) -> CGPoint {
        clamp(CGPoint(x: cursor.x - eye.center.x, y: cursor.y - eye.center.y), to: eye.travel)
    }

    /// Advances the simulation. Returns false once everything has come to rest.
    mutating func step(cursor: CGPoint, dt: CGFloat) -> Bool {
        var moving = false
        for i in eyes.indices {
            let target = Self.target(for: eyes[i], cursor: cursor)
            if style.isLoose {
                stepLoose(i, target: target, dt: dt)
            } else {
                let k = 1 - exp(-28 * dt)
                offsets[i].x += (target.x - offsets[i].x) * k
                offsets[i].y += (target.y - offsets[i].y) * k
            }
            let distance = hypot(target.x - offsets[i].x, target.y - offsets[i].y)
            let speed = hypot(velocities[i].x, velocities[i].y)
            if distance < 0.05, speed < 0.5 {
                offsets[i] = target
                velocities[i] = .zero
            } else {
                moving = true
            }
        }

        let wanted = Self.dilation(cursor: cursor, canvas: style.canvas)
        dilation += (wanted - dilation) * (1 - exp(-6 * dt))
        if abs(wanted - dilation) < 0.005 { dilation = wanted } else { moving = true }
        return moving
    }

    /// Moving the window leaves loose pupils behind for a moment.
    mutating func shake(by delta: CGPoint) {
        guard style.isLoose else { return }
        for i in eyes.indices {
            offsets[i] = Self.clamp(CGPoint(x: offsets[i].x - delta.x, y: offsets[i].y - delta.y),
                                    to: eyes[i].travel)
        }
    }

    private mutating func stepLoose(_ i: Int, target: CGPoint, dt: CGFloat) {
        let steps = max(1, Int((dt * 240).rounded(.up)))
        let h = dt / CGFloat(steps)
        for _ in 0..<steps {
            velocities[i].x += ((target.x - offsets[i].x) * 220 - velocities[i].x * 7) * h
            velocities[i].y += ((target.y - offsets[i].y) * 220 - velocities[i].y * 7) * h
            let next = CGPoint(x: offsets[i].x + velocities[i].x * h, y: offsets[i].y + velocities[i].y * h)
            let inside = Self.clamp(next, to: eyes[i].travel)
            if inside != next {
                // Hit the rim: drop the outward part of the velocity and bounce a little.
                let length = max(hypot(inside.x, inside.y), 0.001)
                let n = CGPoint(x: inside.x / length, y: inside.y / length)
                let outward = velocities[i].x * n.x + velocities[i].y * n.y
                if outward > 0 {
                    velocities[i].x -= n.x * outward * 1.4
                    velocities[i].y -= n.y * outward * 1.4
                }
            }
            offsets[i] = inside
        }
    }

    private static func clamp(_ p: CGPoint, to travel: CGSize) -> CGPoint {
        let reach = hypot(p.x / travel.width, p.y / travel.height)
        return reach <= 1 ? p : CGPoint(x: p.x / reach, y: p.y / reach)
    }

    private static func dilation(cursor: CGPoint, canvas: CGSize) -> CGFloat {
        let distance = hypot(cursor.x - canvas.width / 2, cursor.y - canvas.height / 2)
        return 1 - min(max((distance - 100) / 500, 0), 1)
    }
}
