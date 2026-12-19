import Foundation
import TDShim

/// A collectible gift as the watch shows it: the name, the number, the backdrop's colours and the two animations
/// (the model and the symbol of the pattern).
struct CollectibleGift: Identifiable, Equatable, Hashable, Codable {
    struct Colors: Equatable, Hashable, Codable {
        /// 0xRRGGBB, as `upgradedGiftBackdropColors` sends them.
        let center: Int
        let edge: Int
        let symbol: Int
        let text: Int
    }

    let id: Int64
    let title: String
    let number: Int
    let colors: Colors
    /// TDLib's file ids. They are good for one run of the app only: what has to outlive it is copied by `GiftFaceStore`.
    let modelFileId: Int
    let symbolFileId: Int
}

extension CollectibleGift {
    /// nil for a gift that was not upgraded: it has no backdrop, no symbol and no number to put on a face.
    init?(_ received: ReceivedGift) {
        guard case .sentGiftUpgraded(let sent) = received.gift else { return nil }
        let gift = sent.gift
        guard stickerFormatKind(gift.model.sticker.format) == .tgs else { return nil }
        self.init(
            id: gift.id.rawValue,
            title: gift.title,
            number: gift.number,
            colors: Colors(
                center: gift.backdrop.colors.centerColor,
                edge: gift.backdrop.colors.edgeColor,
                symbol: gift.backdrop.colors.symbolColor,
                text: gift.backdrop.colors.textColor
            ),
            modelFileId: gift.model.sticker.sticker.id,
            symbolFileId: gift.symbol.sticker.sticker.id
        )
    }
}

/// A gift with both of its animations on the disk: everything a face needs to be drawn without a connection.
struct FaceGift: Identifiable, Equatable {
    let gift: CollectibleGift
    let modelURL: URL
    let symbolURL: URL

    var id: Int64 { gift.id }
}
