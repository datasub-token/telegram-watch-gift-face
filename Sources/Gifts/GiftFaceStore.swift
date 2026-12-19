import Foundation
import Observation
import OSLog

/// The gift chosen as the watch face and whether the face is up.
///
/// The two animations are copied out of TDLib's cache, so the face is there at once when Telegram opens: before the
/// account has connected, and without a network at all. Leave Telegram on the face and it opens on the face.
@Observable
@MainActor
final class GiftFaceStore {
    private(set) var current: FaceGift?
    private(set) var isShown = false

    /// The note about "Return to Clock" was read once on this watch.
    var hasSeenNote: Bool {
        get { defaults.bool(forKey: "giftFace.note") }
        set { defaults.set(newValue, forKey: "giftFace.note") }
    }

    private let key: String
    private let directory: URL
    private let defaults: UserDefaults
    private let logger = Logger(subsystem: "org.telegram.TelegramWatch", category: "giftface")

    init(accountId: UUID, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = "giftFace.\(accountId.uuidString)"
        directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("giftface", isDirectory: true)
            .appendingPathComponent(accountId.uuidString, isDirectory: true)
        guard let data = defaults.data(forKey: key), let gift = try? JSONDecoder().decode(CollectibleGift.self, from: data) else { return }
        let saved = faceGift(for: gift)
        guard FileManager.default.fileExists(atPath: saved.modelURL.path) else { return }
        current = saved
        isShown = defaults.bool(forKey: key + ".shown")
    }

    /// Makes `gift` the face. The copies are written first: a face that cannot be kept is not set.
    @discardableResult
    func set(_ gift: FaceGift) -> Bool {
        let saved = faceGift(for: gift.gift)
        guard gift.modelURL != saved.modelURL else { return true }
        do {
            let files = FileManager.default
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            for (from, to) in [(gift.modelURL, saved.modelURL), (gift.symbolURL, saved.symbolURL)] where !files.fileExists(atPath: to.path) {
                try files.copyItem(at: from, to: to)
            }
            defaults.set(try JSONEncoder().encode(gift.gift), forKey: key)
        } catch {
            logger.warning("couldn't keep the face: \(error.localizedDescription, privacy: .public)")
            return false
        }
        let old = current
        current = saved
        if let old, old.id != saved.id {
            try? FileManager.default.removeItem(at: old.modelURL)
            try? FileManager.default.removeItem(at: old.symbolURL)
        }
        return true
    }

    func show() {
        guard current != nil else { return }
        isShown = true
        defaults.set(true, forKey: key + ".shown")
    }

    func hide() {
        isShown = false
        defaults.set(false, forKey: key + ".shown")
    }

    /// The account is leaving this watch, and its gift with it.
    func clear() {
        hide()
        current = nil
        defaults.removeObject(forKey: key)
        try? FileManager.default.removeItem(at: directory)
    }

    private func faceGift(for gift: CollectibleGift) -> FaceGift {
        FaceGift(
            gift: gift,
            modelURL: directory.appendingPathComponent("\(gift.id)-model.tgs"),
            symbolURL: directory.appendingPathComponent("\(gift.id)-symbol.tgs")
        )
    }
}
