import CoreGraphics
import Foundation

/// One gift hops up and another one lands. All of it is a function of the seconds since the tap, so the face can be
/// drawn for any moment and nothing has to be kept in step with anything else.
enum GiftHop {
    static let crouch = 7.0 / 60
    static let rise = 10.0 / 60
    static let fall = 9.0 / 60
    /// The top of the hop: one gift goes into a blur and the other comes out of it.
    static let top = crouch + rise
    static let landing = crouch + rise + fall
    static let end = landing + 0.95

    struct Pose: Equatable {
        /// Up, in parts of the hop's height.
        var lift: CGFloat = 0
        var width: CGFloat = 1
        var height: CGFloat = 1
    }

    /// It gathers, leaps, falls and settles like something soft. `power` below 1 is a bounce on the spot.
    static func pose(at t: Double, power: Double = 1) -> Pose {
        guard t > 0, t < end else { return Pose() }
        var lift = 0.0
        var stretch = 1.0
        if t < crouch {
            stretch = 1 - 0.15 * sin(t / crouch * .pi / 2)
        } else if t < top {
            let p = (t - crouch) / rise
            lift = 1 - (1 - p) * (1 - p)
            let q = min(p / 0.6, 1)
            stretch = p < 0.6 ? 0.85 + 0.24 * smooth(q) : 1.09 - 0.09 * sin((p - 0.6) / 0.4 * .pi / 2)
        } else if t < landing {
            let p = (t - top) / fall
            lift = 1 - p * p
            stretch = 1 + 0.07 * p
        } else {
            let p = t - landing
            stretch = 1 + 0.07 * exp(-40 * p) - 0.25 * exp(-5.6 * p) * sin(2 * .pi * 2.5 * p)
        }
        stretch = 1 + (stretch - 1) * power
        return Pose(lift: lift * power, width: 1 - (stretch - 1) * 0.72, height: stretch)
    }

    /// How much of the gift that leaves (`arriving` false) or comes is there: 1 sharp and whole, 0 gone into the blur.
    static func presence(at t: Double, arriving: Bool) -> Double {
        arriving ? smooth((t - (top - 2 / 60)) / (6 / 60)) : 1 - smooth((t - (top - 4 / 60)) / (6 / 60))
    }

    /// The new colour running out from under the gift that has landed: 0 nothing, 1 the whole screen.
    static func flood(at t: Double) -> Double {
        let p = clamped((t - landing) / (32 / 60))
        return 1 - pow(1 - p, 2.6)
    }

    /// The landing throws the symbols out, the near ring first, a little past their places and back.
    static func spread(at t: Double, ring: Int) -> Double {
        let p = clamped((t - landing - Double(ring) * 2.5 / 60) / (34 / 60)) - 1
        return 1 + 2.1 * p * p * p + 1.1 * p * p
    }

    private static func clamped(_ v: Double) -> Double { min(max(v, 0), 1) }
    private static func smooth(_ v: Double) -> Double { let p = clamped(v); return p * p * (3 - 2 * p) }
}
