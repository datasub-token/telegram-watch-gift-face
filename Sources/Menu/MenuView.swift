import SwiftUI
import TDShim

/// The first screen: the person on top and the parts of the app under it, as Settings on the iPhone.
struct MenuView: View {
    let chatList: ChatListStore
    let gifts: GiftsStore
    let face: GiftFaceStore

    @Environment(TDClient.self) private var client
    @State private var route: Route?
    @State private var noteGift: FaceGift?

    private enum Route: Hashable, Identifiable {
        case accounts, chats, gifts, contacts
        var id: Self { self }
    }

    var body: some View {
        NavigationStack {
            List {
                if let me = client.me {
                    row(.accounts) { ProfileRowLabel(user: me, gifts: gifts) }
                }
                row(.chats) {
                    MenuRowLabel(title: "Chats", image: "MenuChats", colors: [0x0A84FF], badge: unreadChats)
                }
                row(.gifts) {
                    MenuRowLabel(
                        title: "Gifts",
                        image: "MenuGifts",
                        colors: [0x3BA1F2, 0x39B3B4, 0x34C27D],
                        value: gifts.gifts.isEmpty ? nil : "\(gifts.gifts.count)"
                    )
                }
                row(.contacts) {
                    MenuRowLabel(title: "Contacts", image: "MenuContacts", colors: [0x5E5CE6])
                }
            }
            .listStyle(.plain)
            .navigationTitle {
                Text("Telegram").foregroundStyle(Color.accentColor)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
            .navigationDestination(item: $route) { route in
                switch route {
                case .accounts: AccountsListView()
                case .chats: ChatListView(store: chatList)
                case .gifts: GiftsView(store: gifts, onSetAsFace: setAsFace)
                case .contacts: ContactsView(store: chatList)
                }
            }
        }
        .sheet(item: $noteGift) { gift in
            GiftFaceNoteView {
                face.hasSeenNote = true
                noteGift = nil
                showFace(gift)
            }
        }
        .task {
            if gifts.loadState == .idle { await gifts.load() }
        }
        .accessibilityIdentifier("menuView")
    }

    private func row(_ to: Route, @ViewBuilder label: () -> some View) -> some View {
        Button { route = to } label: { label() }
            .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 12))
            .accessibilityIdentifier("menu.\(to)")
    }

    private var unreadChats: Int {
        chatList.chats.lazy.filter { $0.unreadCount > 0 && !$0.isMuted }.count
    }

    private func setAsFace(_ gift: FaceGift) {
        if face.hasSeenNote {
            showFace(gift)
        } else {
            noteGift = gift
        }
    }

    private func showFace(_ gift: FaceGift) {
        guard face.set(gift) else { return }
        withAnimation(.smooth(duration: 0.45)) { face.show() } completion: {
            // Behind the face, out of sight: a swipe away from it comes back to the menu.
            route = nil
        }
    }
}

/// One row: the iPhone's icon tile, the title, and a badge or a number at the end.
private struct MenuRowLabel: View {
    let title: String
    let image: String
    let colors: [Int]
    var badge = 0
    var value: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(LinearGradient(colors: colors.map(Color.init(giftColor:)), startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    Image(image)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.white)
                }
                .frame(width: 28, height: 28)
            Text(title)
                .font(.body)
                .lineLimit(1)
            Spacer(minLength: 4)
            if badge > 0 {
                Text("\(badge)")
                    .font(.system(size: 13, weight: .semibold))
                    .monospacedDigit()
                    .padding(.horizontal, 5)
                    .frame(minWidth: 20, minHeight: 20)
                    .background(Capsule().fill(Color.accentColor))
                    .foregroundStyle(.white)
            } else if let value {
                Text(value).foregroundStyle(.secondary)
            }
        }
    }
}

private struct ProfileRowLabel: View {
    let user: User
    let gifts: GiftsStore

    private var name: String {
        [user.firstName, user.lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }

    private var avatar: AvatarVisual {
        let photo = user.profilePhoto
        return AvatarVisual(
            kind: .normal,
            initials: avatarInitials(from: name),
            colorIndex: paletteIndex(for: user.id),
            photoFileId: photo?.small.id,
            photoLocalPath: photo.flatMap { gifts.localURL(fileId: $0.small.id)?.path },
            mini: photo?.minithumbnail?.data
        )
    }

    var body: some View {
        HStack(spacing: 8) {
            AvatarView(avatar: avatar, onRequestDownload: { gifts.request(fileId: $0) }, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(name)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                if let username = user.usernames?.activeUsernames.first {
                    Text(verbatim: "@\(username)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
