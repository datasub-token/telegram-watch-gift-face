import SwiftUI
import UIKit

extension Color {
    init(giftColor rgb: Int) {
        self.init(
            red: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}

/// A gift's backdrop: the edge colour, the glow of the centre colour round the model, and the symbols on it.
struct GiftBackdropView: View {
    let colors: CollectibleGift.Colors
    let symbol: UIImage?
    let symbols: [GiftPattern.Symbol]
    /// The middle of the model in this view.
    let centre: CGPoint
    let glow: CGFloat
    /// The wrist's tilt, −1…1 on both axes. The further a symbol stands from the model, the more it travels, so the
    /// pattern reads as something deep behind the gift.
    var tilt: CGSize = .zero
    /// The seconds the symbols drift by; nil keeps them still.
    var drift: Double? = nil
    /// 0: a ring is gathered behind the model, 1: in its place.
    var spread: (Int) -> Double = { _ in 1 }

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(Path(bounds), with: .radialGradient(
                Gradient(colors: [Color(giftColor: colors.center), Color(giftColor: colors.edge)]),
                center: centre,
                startRadius: 0,
                endRadius: glow
            ))
            guard let symbol else { return }
            var image = context.resolve(Image(uiImage: symbol).renderingMode(.template))
            for item in symbols {
                let place = spread(item.ring)
                guard place > 0.01 else { continue }
                let depth = 5 + hypot(item.x, item.y) * 0.085
                var x = centre.x + item.x * place + tilt.width * depth
                var y = centre.y + item.y * place + tilt.height * depth
                if let drift {
                    // Each on a phase of its own, by the golden angle: no two neighbours move in step.
                    let phase = Double(item.id) * 2.399963, turn = 2 * Double.pi * drift / 3
                    x += sin(turn + phase) * 0.9
                    y += cos(turn + phase * 1.7) * 0.9
                }
                let side = item.side * min(place, 1)
                image.shading = .color(Color(giftColor: colors.symbol).opacity(item.opacity * min(place * 1.6, 1)))
                context.draw(image, in: CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side))
            }
        }
    }
}
