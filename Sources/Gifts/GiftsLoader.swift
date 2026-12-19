import Foundation
import TDShim

/// Seam between `GiftsStore` and TDLib, as `StickerPickerLoader` is for stickers.
protocol GiftsLoader: Sendable {
    func collectibleGifts(ownerId: Int64, offset: String) async throws -> ReceivedGifts
    func wear(_ gift: CollectibleGift) async throws
    func downloadFile(fileId: Int, priority: Int) async throws -> File
}

struct TDLibGiftsLoader: GiftsLoader {
    let client: TDLibClient

    func collectibleGifts(ownerId: Int64, offset: String) async throws -> ReceivedGifts {
        try await client.getReceivedGifts(
            businessConnectionId: nil,
            collectionId: 0,
            excludeHosted: false,
            excludeNonUpgradable: true,
            excludeSaved: false,
            excludeUnlimited: true,
            excludeUnsaved: false,
            excludeUpgradable: true,
            excludeUpgraded: false,
            excludeWithoutColors: false,
            limit: 50,
            offset: offset,
            ownerId: .messageSenderUser(.init(userId: ownerId)),
            sortByPrice: false
        )
    }

    func wear(_ gift: CollectibleGift) async throws {
        // Only the id goes to the server; the rest is what TDLib shows until the answer comes.
        _ = try await client.setEmojiStatus(emojiStatus: EmojiStatus(
            expirationDate: 0,
            type: .emojiStatusTypeUpgradedGift(.init(
                backdropColors: UpgradedGiftBackdropColors(
                    centerColor: gift.colors.center,
                    edgeColor: gift.colors.edge,
                    symbolColor: gift.colors.symbol,
                    textColor: gift.colors.text
                ),
                giftName: "",
                giftTitle: gift.title,
                modelCustomEmojiId: 0,
                symbolCustomEmojiId: 0,
                upgradedGiftId: TdInt64(gift.id)
            ))
        ))
    }

    func downloadFile(fileId: Int, priority: Int) async throws -> File {
        // synchronous=false → TDLib returns immediately and streams progress via updateFile.
        try await client.downloadFile(fileId: fileId, limit: 0, offset: 0, priority: priority, synchronous: false)
    }
}
