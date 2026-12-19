import SwiftUI

/// Shown once, before the first face: what watchOS allows and the one setting that makes the gift stay on the wrist.
struct GiftFaceNoteView: View {
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Keep It on Your Wrist")
                    .font(.headline)
                Text("Apple Watch only takes faces made by Apple, so this one lives in Telegram.")
                Text("To see your gift every time you raise your wrist, open Settings › General › Return to Clock › Telegram and choose After 1 hour.")
                    .foregroundStyle(.secondary)
                Button("Got It", action: onDone)
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
            }
            .font(.footnote)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
        }
        .accessibilityIdentifier("giftFaceNote")
    }
}
