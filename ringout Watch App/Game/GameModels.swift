import CoreGraphics
import SpriteKit

enum PolarMath {
    static func point(angle: CGFloat, radius: CGFloat, center: CGPoint) -> CGPoint {
        CGPoint(
            x: center.x + cos(angle) * radius,
            y: center.y + sin(angle) * radius
        )
    }

    static func angle(for point: CGPoint, center: CGPoint) -> CGFloat {
        atan2(point.y - center.y, point.x - center.x)
    }

    static func radius(for point: CGPoint, center: CGPoint) -> CGFloat {
        hypot(point.x - center.x, point.y - center.y)
    }

    static func normalizeAngle(_ angle: CGFloat) -> CGFloat {
        var value = angle.truncatingRemainder(dividingBy: .pi * 2)
        if value < 0 { value += .pi * 2 }
        return value
    }

    static func angularDistance(from a: CGFloat, to b: CGFloat) -> CGFloat {
        let delta = abs(normalizeAngle(a) - normalizeAngle(b))
        return min(delta, (.pi * 2) - delta)
    }
}

enum Palette {
    static let background = SKColor.white
    static let innerCircle = SKColor(white: 0.80, alpha: 1)
    static let ball = SKColor(red: 0.13, green: 0.13, blue: 0.15, alpha: 1)
    static let controlText = SKColor(white: 0.45, alpha: 1)
    static let arpBar = SKColor(red: 0.29, green: 0.73, blue: 0.36, alpha: 1)
    static let focus = SKColor(red: 0.98, green: 0.45, blue: 0.36, alpha: 1)

    /// Outer-ring segments: uniform grey when idle, a single accent when active.
    static let segmentInactive = SKColor(white: 0.85, alpha: 1)
    static let segmentActive = SKColor(red: 0.20, green: 0.55, blue: 0.95, alpha: 1)

    /// Brick fill colours (cycled by placement order).
    static let brickColors: [SKColor] = [
        SKColor(red: 0.96, green: 0.42, blue: 0.38, alpha: 1),
        SKColor(red: 0.36, green: 0.60, blue: 0.95, alpha: 1),
        SKColor(red: 0.98, green: 0.68, blue: 0.26, alpha: 1),
    ]
}
