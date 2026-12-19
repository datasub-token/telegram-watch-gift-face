import CoreMotion
import Foundation

/// How far the wrist has turned from where it has been resting, −1…1 on both axes.
///
/// The rest position follows the wrist slowly, so the pattern comes back to its place however the arm is held. The
/// value is read by a view that redraws on its own clock, so nothing is published.
@MainActor
final class WristTilt {
    private(set) var value: CGSize = .zero

    private let manager = CMMotionManager()
    private var rest: (x: Double, y: Double)?

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity else { return }
            MainActor.assumeIsolated { self?.take(x: gravity.x, y: gravity.y) }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        rest = nil
        value = .zero
    }

    private func take(x: Double, y: Double) {
        var rest = rest ?? (x, y)
        rest.x += (x - rest.x) * 0.012      // ≈ 2.8 s at 30 updates a second
        rest.y += (y - rest.y) * 0.012
        self.rest = rest
        func reach(_ v: Double) -> Double { tanh(v * 2.2) }
        value.width += (reach(x - rest.x) - value.width) * 0.25
        value.height += (reach(rest.y - y) - value.height) * 0.25
    }
}
