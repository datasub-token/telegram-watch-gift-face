import SwiftUI
import WatchKit

/// One gift over the whole screen, with the two things to do with it: wear it and put it on the watch face.
struct GiftPageView: View {
    let gift: CollectibleGift
    let store: GiftsStore
    let onSetAsFace: (FaceGift) -> Void

    @State private var opened = Foundation.Date()
    @State private var isWearing = false
    @State private var wearFailed = false

    private var ready: FaceGift? { store.faceGift(gift) }

    var body: some View {
        GeometryReader { proxy in
            let metrics = GiftFaceMetrics(size: proxy.size)
            ZStack {
                GiftBackdropView(
                    colors: gift.colors,
                    symbol: ready.flatMap { GiftAnimations.shared.symbol($0.symbolURL) },
                    symbols: metrics.symbols,
                    centre: metrics.centre,
                    glow: metrics.glow
                )
                if let ready {
                    TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                        GiftModelView(url: ready.modelURL, side: metrics.model, time: timeline.date.timeIntervalSince(opened))
                    }
                    .position(metrics.centre)
                    .transition(.blurReplace)
                }
            }
            .animation(.smooth(duration: 0.3), value: ready)
        }
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            Button {
                guard let ready else { return }
                WKInterfaceDevice.current().play(.success)
                onSetAsFace(ready)
            } label: {
                Text("Set as Watch Face")
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 38)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Capsule())
            .padding(.horizontal, 17)
            .disabled(ready == nil)
            .accessibilityIdentifier("setAsWatchFace")
        }
        .navigationTitle(gift.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await wear() }
                } label: {
                    if store.wornGiftId == gift.id {
                        Image(systemName: "checkmark")
                    } else {
                        Image("GiftWear").renderingMode(.template)
                    }
                }
                .disabled(isWearing)
                .accessibilityLabel("Wear")
            }
        }
        .alert("Couldn't wear this gift", isPresented: $wearFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Wearing a gift next to your name needs Telegram Premium.")
        }
        .onAppear { store.prepare(gift, priority: 16) }
    }

    private func wear() async {
        isWearing = true
        let worn = await store.wear(gift)
        isWearing = false
        WKInterfaceDevice.current().play(worn ? .success : .failure)
        wearFailed = !worn
    }
}
