import CoreGraphics
import Foundation

/// Where the symbols of a gift's backdrop stand: Telegram's own pattern, five rings of six round the model.
///
/// The numbers are the iPhone app's. On a face they follow the profile's cover (`PeerInfoCoverComponent`: rings 28 pt
/// apart for a 136 pt model, odd rings turned by 30°), in a cell the gift cell (`GiftItemComponent`, 116.67 pt wide).
enum GiftPattern {
    struct Symbol: Identifiable, Equatable {
        let id: Int
        let ring: Int
        /// From the middle of the model.
        let x: CGFloat
        let y: CGFloat
        let side: CGFloat
        let opacity: Double
    }

    private static let sides: [CGFloat] = [
        20, 15, 20, 16, 20, 18, 17, 16, 17, 20, 15, 15, 15, 15, 16,
        15, 18, 15, 18, 20, 17, 15, 18, 19, 17, 15, 19, 16, 16, 18
    ].map { $0 / 21.58 }

    /// The symbols round a model `side` points wide. `isQuiet` drops a symbol that would lie under the words.
    static func face(model side: CGFloat, isQuiet: (CGPoint) -> Bool = { _ in false }) -> [Symbol] {
        let k = side / 136
        return rings { ring in
            // The first ring stands a little further out than on the cover: on a small screen it hid behind the model.
            let distance = (84 + 28 * CGFloat(ring)) * k
            return (distance, 26 * k, 0.44 * Double(1 - distance / (209 * k)))
        }.filter { !isQuiet(CGPoint(x: $0.x, y: $0.y)) }
    }

    static func cell(side: CGFloat) -> [Symbol] {
        let k = side / 116.67
        return rings { ring in
            let distance = ((88 / 2 + 22) * 0.6 + 28 * 0.6 * CGFloat(ring)) * k
            return (distance, 26 * 0.83 * k, 0.6 * Double(1 - distance / (116.67 * 0.75 * k)))
        }
    }

    private static func rings(_ metrics: (Int) -> (distance: CGFloat, side: CGFloat, opacity: Double)) -> [Symbol] {
        var result: [Symbol] = []
        for ring in 0..<5 {
            let m = metrics(ring)
            guard m.opacity > 0.015 else { break }
            for index in 0..<6 {
                let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 3 + (ring % 2 == 1 ? .pi / 6 : 0)
                let id = ring * 6 + index
                result.append(Symbol(
                    id: id,
                    ring: ring,
                    x: cos(angle) * m.distance,
                    y: sin(angle) * m.distance,
                    side: m.side * sides[id],
                    opacity: m.opacity
                ))
            }
        }
        return result
    }
}
