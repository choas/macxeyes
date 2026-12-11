import CoreGraphics
import Testing

struct GazeTests {
    @Test(arguments: EyeStyle.allCases)
    func pupilsSettleOnTargetInsideTheirTravel(style: EyeStyle) {
        for cursor in [CGPoint(x: -900, y: 400), CGPoint(x: 2000, y: -700), CGPoint(x: 60, y: 45)] {
            var gaze = Gaze(style: style)
            var moving = true
            var ticks = 0
            while moving, ticks < 600 {
                moving = gaze.step(cursor: cursor, dt: 1 / 60)
                ticks += 1
                for (eye, offset) in zip(gaze.eyes, gaze.offsets) {
                    #expect(hypot(offset.x / eye.travel.width, offset.y / eye.travel.height) <= 1.0001)
                }
            }
            #expect(!moving, "must come to rest, otherwise the display link never pauses")
            for (eye, offset) in zip(gaze.eyes, gaze.offsets) {
                #expect(offset == Gaze.target(for: eye, cursor: cursor))
            }
        }
    }

    @Test func farCursorKeepsItsDirection() {
        let eye = EyeSpec(center: CGPoint(x: 10, y: 10), radii: .init(width: 30, height: 40), travel: .init(width: 10, height: 20))
        let target = Gaze.target(for: eye, cursor: CGPoint(x: 310, y: 410))
        #expect(abs(target.y / target.x - 400.0 / 300.0) < 0.0001)
    }

    @Test func nearCursorIsUnderThePupil() {
        let eye = EyeSpec(center: CGPoint(x: 10, y: 10), radii: .init(width: 30, height: 40), travel: .init(width: 10, height: 20))
        #expect(Gaze.target(for: eye, cursor: CGPoint(x: 14, y: 5)) == CGPoint(x: 4, y: -5))
    }
}
