import Foundation

/// User choices, kept in UserDefaults.
struct Settings {
    private let defaults = UserDefaults.standard

    init() {
        defaults.register(defaults: ["size": 100.0, "blink": true, "onTop": true])
    }

    var style: EyeStyle {
        get { defaults.string(forKey: "style").flatMap(EyeStyle.init) ?? .classic }
        nonmutating set { defaults.set(newValue.rawValue, forKey: "style") }
    }

    /// Points per 100 design units.
    var size: CGFloat {
        get { defaults.double(forKey: "size") }
        nonmutating set { defaults.set(Double(newValue), forKey: "size") }
    }

    var blink: Bool {
        get { defaults.bool(forKey: "blink") }
        nonmutating set { defaults.set(newValue, forKey: "blink") }
    }

    var onTop: Bool {
        get { defaults.bool(forKey: "onTop") }
        nonmutating set { defaults.set(newValue, forKey: "onTop") }
    }

    var clickThrough: Bool {
        get { defaults.bool(forKey: "clickThrough") }
        nonmutating set { defaults.set(newValue, forKey: "clickThrough") }
    }

    /// Center of the eyes in screen coordinates. The center survives style and size changes.
    var center: CGPoint? {
        get {
            guard let p = defaults.array(forKey: "center") as? [Double], p.count == 2 else { return nil }
            return CGPoint(x: p[0], y: p[1])
        }
        nonmutating set { defaults.set(newValue.map { [Double($0.x), Double($0.y)] }, forKey: "center") }
    }
}
