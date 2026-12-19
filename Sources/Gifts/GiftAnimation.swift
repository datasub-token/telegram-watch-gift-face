import RLottieKit
import SwiftUI
import UIKit
import WatchKit

/// The animations on screen now, read once each: a face and the gift that lands on it.
@MainActor
final class GiftAnimations {
    static let shared = GiftAnimations()

    private var models: [URL: LottieAnimation] = [:]
    private var order: [URL] = []
    private let symbols = NSCache<NSURL, UIImage>()
    private let stills = NSCache<NSURL, UIImage>()

    var scale: CGFloat { WKInterfaceDevice.current().screenScale }

    func model(_ url: URL) -> LottieAnimation? {
        if let known = models[url] { return known }
        guard let animation = LottieAnimation(tgsFileURL: url) else { return nil }
        models[url] = animation
        order.append(url)
        if order.count > 3 { models[order.removeFirst()] = nil }
        return animation
    }

    /// The symbol of the pattern, to be drawn in the backdrop's colour: only its shape counts.
    func symbol(_ url: URL) -> UIImage? {
        still(url, side: 26, cache: symbols)?.withRenderingMode(.alwaysTemplate)
    }

    /// The model's first frame, for the grid: many of them at once, and none of them moving.
    func still(_ url: URL, side: CGFloat) -> UIImage? {
        still(url, side: side, cache: stills)
    }

    private func still(_ url: URL, side: CGFloat, cache: NSCache<NSURL, UIImage>) -> UIImage? {
        if let known = cache.object(forKey: url as NSURL) { return known }
        guard let animation = LottieAnimation(tgsFileURL: url),
              let frame = animation.renderFrame(index: 0, size: CGSize(width: side, height: side), scale: scale) else { return nil }
        let image = UIImage(cgImage: frame, scale: scale, orientation: .up)
        cache.setObject(image, forKey: url as NSURL)
        return image
    }
}

/// The model playing round and round. `time` is the seconds since it came on screen; the view holds no clock of its own.
struct GiftModelView: View {
    let url: URL
    let side: CGFloat
    let time: Double

    var body: some View {
        if let frame {
            Image(decorative: frame, scale: GiftAnimations.shared.scale)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
        } else {
            Color.clear.frame(width: side, height: side)
        }
    }

    private var frame: CGImage? {
        guard let animation = GiftAnimations.shared.model(url), animation.frameCount > 0 else { return nil }
        let passed = Int(max(0, time) * Double(animation.frameRate))
        return animation.renderFrame(
            index: passed % animation.frameCount,
            size: CGSize(width: side, height: side),
            scale: GiftAnimations.shared.scale
        )
    }
}
