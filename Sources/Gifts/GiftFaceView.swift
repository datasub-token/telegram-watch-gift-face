import SwiftUI
import UIKit
import WatchKit

/// The numbers of the face, measured for the 211 × 257 pt screen and scaled to the others, which have the same shape.
struct GiftFaceMetrics {
    static let reference = CGSize(width: 211, height: 257)

    let k: CGFloat

    init(size: CGSize) { k = size.width / Self.reference.width }

    var centre: CGPoint { CGPoint(x: Self.reference.width / 2 * k, y: 130 * k) }
    var model: CGFloat { 94 * k }
    var glow: CGFloat { 165 * k }
    var timeY: CGFloat { 45 * k }
    var nameY: CGFloat { 205 * k }
    var numberY: CGFloat { 225 * k }
    /// The gift's head reaches the digits, it does not go over them.
    var hopHeight: CGFloat { 22 * k }

    /// The symbols of a face: none under the time, none under the name.
    var symbols: [GiftPattern.Symbol] {
        let words = [CGRect(x: 0, y: -20, width: 211, height: 90), CGRect(x: 24, y: 184, width: 163, height: 98)]
        return GiftPattern.face(model: model) { p in
            let point = CGPoint(x: (p.x + centre.x) / k, y: (p.y + centre.y) / k)
            return words.contains { $0.contains(point) }
        }
    }
}

/// The watch face: the time, the gift, its name and number, all in the gift's own colour.
///
/// watchOS has no way for an app to add a face of its own, so this one is a screen of Telegram. It behaves like a
/// face: it stays up when the wrist goes down, dims with Always On and wakes with a raise of the wrist. A tap makes
/// the gift hop and lets the next one land; a swipe to the right goes back to Telegram.
struct GiftFaceView: View {
    let store: GiftFaceStore
    /// nil until the account is connected: the face is up before that, with the gift it was left with.
    let gifts: GiftsStore?

    @Environment(\.isLuminanceReduced) private var isDimmed
    @State private var worlds: [World]
    @State private var hop: Hop?
    @State private var tilt = WristTilt()
    @State private var nudge: CGFloat = 0

    /// A gift with its colour and its symbols. The newest one lies on top and runs out from under the landed gift.
    private struct World: Identifiable {
        let id = UUID()
        let gift: FaceGift
        /// When the hop that brought it began; nil for the one the face started with.
        var hopped: Foundation.Date?
        let born: Foundation.Date
    }

    private struct Hop: Equatable {
        let start: Foundation.Date
        let changes: Bool
    }

    init(store: GiftFaceStore, gift: FaceGift, gifts: GiftsStore?) {
        self.store = store
        self.gifts = gifts
        let now = Foundation.Date()
        _worlds = State(initialValue: [World(gift: gift, hopped: nil, born: now)])
        // It comes up with a small bounce, as something just put down.
        _hop = State(initialValue: Hop(start: now.addingTimeInterval(0.1), changes: false))
    }

    var body: some View {
        GeometryReader { proxy in
            let metrics = GiftFaceMetrics(size: proxy.size)
            ZStack {
                TimelineView(.animation(minimumInterval: hop == nil ? 1.0 / 30 : 1.0 / 60, paused: isDimmed)) { timeline in
                    scene(metrics, now: timeline.date)
                }
                words(metrics)
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { land() }
        .gesture(
            DragGesture(minimumDistance: 24).onEnded { drag in
                guard drag.translation.width > 40, abs(drag.translation.height) < drag.translation.width else { return }
                withAnimation(.smooth(duration: 0.4)) { store.hide() }
            }
        )
        // The face has a clock of its own, and the system's small one would stand on top of it.
        ._statusBarHidden(true)
        .onAppear {
            tilt.start()
            prepare()
        }
        .onDisappear { tilt.stop() }
        .onChange(of: isDimmed) { _, dimmed in
            if dimmed {
                tilt.stop()
                finish()
            } else {
                tilt.start()
            }
        }
        .onChange(of: gifts?.gifts) { prepare() }
        .task(id: hop) { await settle() }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("giftFace")
    }

    // MARK: The gift and its colour

    private func scene(_ metrics: GiftFaceMetrics, now: Foundation.Date) -> some View {
        let passed = hop.map { now.timeIntervalSince($0.start) } ?? GiftHop.end
        let pose = GiftHop.pose(at: passed, power: hop?.changes == true ? 1 : 0.45)
        return ZStack {
            ForEach(worlds) { world in
                let since = world.hopped.map { now.timeIntervalSince($0) }
                GiftBackdropView(
                    colors: world.gift.gift.colors,
                    symbol: GiftAnimations.shared.symbol(world.gift.symbolURL),
                    symbols: metrics.symbols,
                    centre: metrics.centre,
                    glow: metrics.glow,
                    tilt: tilt.value,
                    drift: now.timeIntervalSinceReferenceDate,
                    spread: { ring in since.map { GiftHop.spread(at: $0, ring: ring) } ?? 1 }
                )
                .mask { flood(metrics, since.map(GiftHop.flood) ?? 1) }
                .transition(.identity)
            }
            .opacity(isDimmed ? 0.22 : 1)

            ZStack {
                ForEach(worlds) { world in
                    let there = presence(of: world, now: now)
                    GiftModelView(url: world.gift.modelURL, side: metrics.model, time: now.timeIntervalSince(world.born))
                        .scaleEffect(0.66 + 0.34 * there)
                        .blur(radius: 12 * (1 - there))
                        .opacity(there)
                        .transition(.identity)
                }
            }
            .scaleEffect(x: pose.width, y: pose.height, anchor: UnitPoint(x: 0.5, y: 0.9))
            .offset(y: -pose.lift * metrics.hopHeight)
            // It stands nearer than its pattern and leans the other way.
            .offset(x: -tilt.value.width * 2.4, y: -tilt.value.height * 2.4)
            .opacity(isDimmed ? 0.6 : 1)
            .position(metrics.centre)
        }
        .background(.black)
        .animation(.smooth(duration: 0.5), value: isDimmed)
    }

    private func presence(of world: World, now: Foundation.Date) -> Double {
        if world.id == worlds.last?.id {
            return world.hopped.map { GiftHop.presence(at: now.timeIntervalSince($0), arriving: true) } ?? 1
        }
        guard let hop, hop.changes else { return 0 }
        return GiftHop.presence(at: now.timeIntervalSince(hop.start), arriving: false)
    }

    /// A disc round the gift's feet, solid for two thirds and soft from there on.
    @ViewBuilder
    private func flood(_ metrics: GiftFaceMetrics, _ amount: Double) -> some View {
        if amount >= 1 {
            Rectangle()
        } else {
            let radius = 330 * metrics.k * max(0.04, amount)
            RadialGradient(
                stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.66), .init(color: .clear, location: 1)],
                center: UnitPoint(x: 0.5, y: (metrics.centre.y + metrics.model * 0.22) / (GiftFaceMetrics.reference.height * metrics.k)),
                startRadius: 0,
                endRadius: radius
            )
            .opacity(min(1, amount * 8))
        }
    }

    // MARK: The words

    private func words(_ metrics: GiftFaceMetrics) -> some View {
        let gift = (worlds.last?.gift ?? worlds[0].gift).gift
        return ZStack {
            TimelineView(.everyMinute) { timeline in
                Text(timeline.date, format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
                    .font(.system(size: 46 * metrics.k, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .offset(y: -nudge)
            .position(x: metrics.centre.x, y: metrics.timeY)

            ZStack {
                Text(gift.title)
                    .font(.system(size: 19 * metrics.k, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 24 * metrics.k)
                    .position(x: metrics.centre.x, y: metrics.nameY)
                Text(verbatim: "#\(gift.number)")
                    .font(.system(size: 14 * metrics.k, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(giftColor: gift.colors.text))
                    .position(x: metrics.centre.x, y: metrics.numberY)
            }
            .id(gift.id)
            .transition(.blurReplace)
            .opacity(isDimmed ? 0.6 : 1)
        }
        .foregroundStyle(.white)
    }

    // MARK: From gift to gift

    private func prepare() {
        guard let gifts, let id = worlds.last?.gift.id else { return }
        gifts.prepareNext(after: id)
    }

    private func land() {
        guard hop == nil || hop?.changes == false else { return }
        let now = Foundation.Date()
        guard let id = worlds.last?.gift.id, let next = gifts?.next(after: id) else {
            // Nothing else to show, or it has not arrived yet: the gift still answers the finger.
            prepare()
            hop = Hop(start: now, changes: false)
            return
        }
        // Read before the hop, so that the first frame of the new gift does not wait for its file.
        _ = GiftAnimations.shared.model(next.modelURL)
        _ = GiftAnimations.shared.symbol(next.symbolURL)
        hop = Hop(start: now, changes: true)
        withAnimation(.smooth(duration: 0.35).delay(GiftHop.top)) {
            worlds.append(World(gift: next, hopped: now, born: now.addingTimeInterval(GiftHop.top)))
        }
    }

    /// What a hop does on its way: the head nudges the digits, the landing is felt, and the gift that left is let go.
    private func settle() async {
        guard let hop else { return }
        func wait(until t: Double) async { try? await Task.sleep(for: .seconds(max(0, hop.start.addingTimeInterval(t).timeIntervalSinceNow))) }
        if hop.changes {
            await wait(until: GiftHop.top - 4.0 / 60)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.09)) { nudge = 2.2 }
            await wait(until: GiftHop.top + 2.0 / 60)
            withAnimation(.spring(duration: 0.5, bounce: 0.5)) { nudge = 0 }
            await wait(until: GiftHop.landing)
            guard !Task.isCancelled else { return }
            WKInterfaceDevice.current().play(.click)
        }
        await wait(until: GiftHop.end)
        guard !Task.isCancelled else { return }
        finish()
    }

    /// Only the gift that has landed is left, whole and in its place.
    private func finish() {
        nudge = 0
        hop = nil
        guard worlds.count > 1 else { return }
        worlds.removeFirst(worlds.count - 1)
        worlds[0].hopped = nil
        // The gift the face stops on is the one that will be there next time.
        store.set(worlds[0].gift)
        prepare()
    }
}
