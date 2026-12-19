import SwiftUI
import TDShim

/// The people among the chats, by name. A tap opens the chat, as in the chat list.
struct ContactsView: View {
    let store: ChatListStore

    @Environment(TDClient.self) private var client
    @State private var opener = ChatOpener()

    private var people: [ChatRow] {
        store.chats
            .filter {
                guard case .chatTypePrivate = $0.chatType else { return false }
                return $0.avatar.kind == .normal
            }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        List {
            if people.isEmpty {
                Text("No contacts yet")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .listRowBackground(Color.clear)
            }
            ForEach(people) { row in
                Button {
                    opener.open(row, makeStore: client.makeChatHistoryStore)
                } label: {
                    HStack(spacing: 8) {
                        AvatarView(
                            avatar: row.avatar,
                            onRequestDownload: { store.requestFileDownload(fileId: $0) },
                            onCancelDownload: { store.cancelFileDownload(fileId: $0) },
                            size: 28
                        )
                        Text(row.title)
                            .font(.system(size: 16, weight: .semibold))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10))
            }
        }
        .listStyle(.plain)
        .navigationTitle {
            Text("Contacts").foregroundStyle(Color.accentColor)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $opener.target) { target in
            MessageListView(row: target.row, store: target.store)
        }
        .accessibilityIdentifier("contactsView")
    }
}
