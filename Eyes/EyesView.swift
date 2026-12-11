import AppKit
import QuartzCore

/// Animates the eyes. The display link only runs while something moves.
final class EyesView: NSView {
    var style: EyeStyle {
        didSet {
            gaze = Gaze(style: style)
            blinkStart = nil
            needsDisplay = true
            wake()
        }
    }
    var blinkEnabled: Bool

    private var gaze: Gaze
    private var link: CADisplayLink?
    private var lastTick: CFTimeInterval?
    private var lastOrigin: CGPoint?
    private var blinkStart: CFTimeInterval?
    private var blinkTask: Task<Void, Never>?
    private let blinkDuration: CFTimeInterval = 0.24

    init(style: EyeStyle, blinkEnabled: Bool) {
        self.style = style
        self.blinkEnabled = blinkEnabled
        gaze = Gaze(style: style)
        super.init(frame: .zero)
        // Reports the cursor above the eyes themselves; the global monitor covers the rest.
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseMoved(with event: NSEvent) { wake() }
    override func mouseEntered(with event: NSEvent) { wake() }
    override func mouseExited(with event: NSEvent) { wake() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        link?.invalidate()
        link = nil
        blinkTask?.cancel()
        guard window != nil else { return }

        let link = displayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        self.link = link
        blinkTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(.random(in: 2.5...7)), tolerance: .milliseconds(300))
                guard !Task.isCancelled, let self else { return }
                self.startBlink()
            }
        }
    }

    /// Call when the cursor or the window moved.
    func wake() {
        link?.isPaused = false
    }

    private func startBlink() {
        guard blinkEnabled, style.blinks, window?.occlusionState.contains(.visible) == true else { return }
        blinkStart = CACurrentMediaTime()
        wake()
    }

    private var scale: CGFloat { bounds.height / style.canvas.height }

    @objc private func tick(_ link: CADisplayLink) {
        guard let window, scale > 0 else { return }
        let now = CACurrentMediaTime()
        let dt = min(max(now - (lastTick ?? now - 1 / 60), 0.001), 0.05)
        lastTick = now

        let origin = window.frame.origin
        if let last = lastOrigin, last != origin {
            gaze.shake(by: CGPoint(x: (origin.x - last.x) / scale, y: (origin.y - last.y) / scale))
        }
        lastOrigin = origin

        let mouse = NSEvent.mouseLocation
        let cursor = CGPoint(x: (mouse.x - origin.x) / scale, y: (mouse.y - origin.y) / scale)
        var moving = gaze.step(cursor: cursor, dt: dt)
        if let start = blinkStart {
            if now - start >= blinkDuration { blinkStart = nil } else { moving = true }
        }
        needsDisplay = true
        if !moving {
            link.isPaused = true
            lastTick = nil
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.scaleBy(x: scale, y: scale)
        var blink: CGFloat = 0
        if let start = blinkStart {
            let t = min(max((CACurrentMediaTime() - start) / blinkDuration, 0), 1)
            blink = sin(t * .pi)
        }
        EyeRenderer(ctx: ctx, gaze: gaze, blink: blink).draw()
    }
}
