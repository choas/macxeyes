import CoreGraphics

/// One eye, in design units (origin bottom left, y up).
struct EyeSpec {
    var center: CGPoint
    /// Half width and half height of the eye opening.
    var radii: CGSize
    /// How far the pupil may move from the center on each axis.
    var travel: CGSize
}

enum EyeStyle: String, CaseIterable {
    case classic, cartoon, googly, human, cat, dragon, robot, cyclops, spider

    var title: String {
        switch self {
        case .classic: "Classic (xeyes)"
        case .cartoon: "Cartoon"
        case .googly: "Googly"
        case .human: "Human"
        case .cat: "Cat"
        case .dragon: "Dragon"
        case .robot: "Robot"
        case .cyclops: "Cyclops"
        case .spider: "Spider"
        }
    }

    /// Size of the drawing in design units. 100 units equal the "size" setting in points.
    var canvas: CGSize {
        switch self {
        case .classic: CGSize(width: 150, height: 100)
        case .cartoon: CGSize(width: 128, height: 100)
        case .googly: CGSize(width: 200, height: 100)
        case .human: CGSize(width: 230, height: 70)
        case .cat: CGSize(width: 220, height: 90)
        case .dragon: CGSize(width: 250, height: 100)
        case .robot: CGSize(width: 200, height: 90)
        case .cyclops: CGSize(width: 110, height: 100)
        case .spider: CGSize(width: 190, height: 100)
        }
    }

    var eyes: [EyeSpec] {
        switch self {
        case .classic: pair(38, 112, y: 50, radii: (34, 46), travel: (18, 28))
        case .cartoon: pair(34, 94, y: 50, radii: (30, 44), travel: (12, 25))
        case .googly: pair(50, 150, y: 50, radii: (46, 46), travel: (19, 19))
        case .human: pair(57, 173, y: 33, radii: (50, 25), travel: (24, 8))
        case .cat: pair(55, 165, y: 45, radii: (47, 32), travel: (15, 7))
        case .dragon: pair(64, 186, y: 47, radii: (47, 26), travel: (19, 6))
        case .robot: pair(62, 138, y: 45, radii: (15, 18), travel: (17, 14))
        case .cyclops: [eye(55, 50, radii: (46, 46), travel: (20, 20))]
        case .spider:
            [(70, 42, 24), (120, 42, 24), (32, 58, 15), (158, 58, 15),
             (58, 81, 10), (132, 81, 10), (84, 79, 8), (106, 79, 8)]
                .map { x, y, r in eye(x, y, radii: (r, r), travel: (r * 0.5, r * 0.5)) }
        }
    }

    /// Painted-on and lidless eyes do not blink.
    var blinks: Bool {
        switch self {
        case .classic, .googly, .spider: false
        default: true
        }
    }

    /// Loose pupils that overshoot and rattle.
    var isLoose: Bool { self == .googly }

    private func eye(_ x: CGFloat, _ y: CGFloat, radii: (CGFloat, CGFloat), travel: (CGFloat, CGFloat)) -> EyeSpec {
        EyeSpec(center: CGPoint(x: x, y: y),
                radii: CGSize(width: radii.0, height: radii.1),
                travel: CGSize(width: travel.0, height: travel.1))
    }

    private func pair(_ left: CGFloat, _ right: CGFloat, y: CGFloat,
                      radii: (CGFloat, CGFloat), travel: (CGFloat, CGFloat)) -> [EyeSpec] {
        [eye(left, y, radii: radii, travel: travel), eye(right, y, radii: radii, travel: travel)]
    }
}
