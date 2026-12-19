import Foundation
import Observation
import OSLog
import TDShim

enum GiftsLoadState: Equatable {
    case idle
    case loading
    case loaded
    case failed(String)
}

/// The account's collectible gifts, in the order of the profile, and the files of their animations.
/// Owned by `TDClient`, which feeds it every update.
@Observable
@MainActor
final class GiftsStore {
    private(set) var gifts: [CollectibleGift] = []
    private(set) var loadState: GiftsLoadState = .idle
    /// The gift worn as the emoji status from this watch.
    private(set) var wornGiftId: Int64?

    private let loader: GiftsLoader
    private let logger = Logger(subsystem: "org.telegram.TelegramWatch", category: "gifts")
    private var ownerId: Int64?
    private var files: [Int: File] = [:]
    private var requestedFileIds: Set<Int> = []

    init(loader: GiftsLoader, ownerId: Int64?) {
        self.loader = loader
        self.ownerId = ownerId
    }

    func setOwner(_ id: Int64) {
        guard ownerId != id else { return }
        ownerId = id
        Task { await load() }
    }

    func handle(_ update: Update) {
        // Every chat's photos come through here too; only the files asked for are kept.
        if case .updateFile(let upd) = update, requestedFileIds.contains(upd.file.id) {
            files[upd.file.id] = upd.file
        }
    }

    // MARK: The list

    func load() async {
        guard let ownerId, loadState != .loading else { return }
        loadState = .loading
        var found: [CollectibleGift] = []
        var offset = ""
        do {
            // A page can hold nothing that fits and still point at the next one.
            repeat {
                let page = try await loader.collectibleGifts(ownerId: ownerId, offset: offset)
                found += page.gifts.compactMap(CollectibleGift.init)
                offset = page.nextOffset
                gifts = found
            } while !offset.isEmpty && found.count < 200
            loadState = .loaded
        } catch {
            logger.warning("getReceivedGifts failed: \(error.localizedDescription, privacy: .public)")
            loadState = found.isEmpty ? .failed("Couldn't load gifts") : .loaded
        }
    }

    // MARK: The files

    func localURL(fileId: Int) -> URL? {
        guard let file = files[fileId], file.local.isDownloadingCompleted, !file.local.path.isEmpty else { return nil }
        return URL(fileURLWithPath: file.local.path)
    }

    func request(fileId: Int, priority: Int = 2) {
        guard requestedFileIds.insert(fileId).inserted else { return }
        Task { [logger, loader] in
            do {
                let file = try await loader.downloadFile(fileId: fileId, priority: priority)
                // A file that is on the disk already comes back complete and gets no updateFile.
                if self.files[fileId]?.local.isDownloadingCompleted != true {
                    self.files[fileId] = file
                }
            } catch {
                self.requestedFileIds.remove(fileId)
                logger.warning("gift download fileId=\(fileId, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    func prepare(_ gift: CollectibleGift, priority: Int = 2) {
        request(fileId: gift.modelFileId, priority: priority)
        request(fileId: gift.symbolFileId, priority: priority)
    }

    func faceGift(_ gift: CollectibleGift) -> FaceGift? {
        guard let model = localURL(fileId: gift.modelFileId), let symbol = localURL(fileId: gift.symbolFileId) else { return nil }
        return FaceGift(gift: gift, modelURL: model, symbolURL: symbol)
    }

    // MARK: The face's tour

    /// The gift after `id` whose animations are here, going round; nil when there is no other one to show yet.
    func next(after id: Int64) -> FaceGift? {
        let start = gifts.firstIndex { $0.id == id } ?? -1
        return round(from: start).lazy.filter { $0.id != id }.compactMap(faceGift).first
    }

    /// Fetches the two gifts after `id` ahead of time, so that a tap on the face does not have to wait.
    func prepareNext(after id: Int64) {
        let start = gifts.firstIndex { $0.id == id } ?? -1
        for gift in round(from: start).prefix(2) { prepare(gift, priority: 8) }
    }

    private func round(from index: Int) -> [CollectibleGift] {
        guard !gifts.isEmpty else { return [] }
        return (1...gifts.count).map { gifts[(index + $0) % gifts.count] }
    }

    // MARK: Wearing

    func wear(_ gift: CollectibleGift) async -> Bool {
        do {
            try await loader.wear(gift)
            wornGiftId = gift.id
            return true
        } catch {
            logger.warning("setEmojiStatus failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
