import SwiftUI

struct CreditsSheet: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    /// The sheet reads the model itself, so it updates when the credits arrive.
    let model: MapViewModel

    var body: some View {
        NavigationStack {
            List {
                if let credits = model.credits, !credits.sources.isEmpty {
                    ForEach(credits.sources, id: \.self) { Text($0) }
                    if let licence = credits.licence { Text(licence) }
                } else {
                    Text(.creditsEmpty)
                }
            }
            .font(theme.typography.body)
            .navigationTitle(Text(.mapCredits))
            .navigationBarTitleDisplayMode(.inline)
            .task { await model.loadCredits() }
            .toolbar {
                Button { dismiss() } label: { Text(.creditsDone) }
            }
        }
    }
}
