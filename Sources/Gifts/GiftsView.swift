import SwiftUI

/// The collectible gifts of the account, two in a row. A tap opens one out of its cell.
struct GiftsView: View {
    let store: GiftsStore
    let onSetAsFace: (FaceGift) -> Void

    @State private var opened: CollectibleGift?
    @Namespace private var cells

    private let columns = [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)]

    var body: some View {
        ScrollView {
            if store.gifts.isEmpty {
                empty.frame(maxWidth: .infinity, minHeight: 120)
            } else {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(store.gifts) { gift in
                        Button { opened = gift } label: {
                            GiftCellView(gift: gift, store: store)
                        }
                        .buttonStyle(GiftCellButtonStyle())
                        .matchedTransitionSource(id: gift.id, in: cells)
                    }
                }
                .padding(.horizontal, 2)
            }
        }
        .navigationTitle {
            Text("Gifts").foregroundStyle(Color.accentColor)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $opened) { gift in
            GiftPageView(gift: gift, store: store, onSetAsFace: onSetAsFace)
                .navigationTransition(.zoom(sourceID: gift.id, in: cells))
        }
        .task {
            if store.gifts.isEmpty { await store.load() }
        }
        .accessibilityIdentifier("giftsView")
    }

    @ViewBuilder
    private var empty: some View {
        switch store.loadState {
        case .failed(let message):
            VStack(spacing: 8) {
                Text(message).foregroundStyle(.secondary)
                Button("Retry") { Task { await store.load() } }
            }
        case .loaded:
            Text("No collectible gifts yet")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        case .idle, .loading:
            LoadingView(label: "Loading gifts…")
        }
    }
}

/// A gift as the iPhone's gift cell has it: the backdrop, the pattern and the model. It stands still, as the
/// stickers of the picker do: a whole grid of playing animations is too much for a watch.
struct GiftCellView: View {
    let gift: CollectibleGift
    let store: GiftsStore

    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.width
            // The model takes 88 of the cell's 116.67 points.
            let model = side * 88 / 116.67
            ZStack {
                GiftBackdropView(
                    colors: gift.colors,
                    symbol: store.localURL(fileId: gift.symbolFileId).flatMap { GiftAnimations.shared.symbol($0) },
                    symbols: GiftPattern.cell(side: side),
                    centre: CGPoint(x: side / 2, y: side / 2),
                    glow: side / 2
                )
                if let url = store.localURL(fileId: gift.modelFileId), let image = GiftAnimations.shared.still(url, side: model) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: model, height: model)
                        .transition(.blurReplace)
                }
            }
            .animation(.smooth(duration: 0.3), value: store.localURL(fileId: gift.modelFileId))
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onAppear { store.prepare(gift) }
        .accessibilityLabel(Text(verbatim: "\(gift.title) #\(gift.number)"))
    }
}

private struct GiftCellButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.smooth(duration: 0.2), value: configuration.isPressed)
    }
}
