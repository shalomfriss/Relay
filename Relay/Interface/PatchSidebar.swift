import SwiftUI

struct PatchSidebar: View {
    let store: RackStore
    @State private var search = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Patch Library", systemImage: "square.stack")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.text)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10))
                    .accessibilityHidden(true)
                TextField("Find a preset", text: $search)
                    .font(.system(size: 11))
                    .textFieldStyle(.plain)
            }
            .padding(7)
            .background(.black.opacity(0.18), in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Theme.border) }
            .foregroundStyle(Theme.secondary)

            ScrollView {
                let starters = FactoryPatch.starters.filter(matches)
                let genres = FactoryPatch.genrePatches.filter(matches)
                VStack(alignment: .leading, spacing: 13) {
                    if !starters.isEmpty {
                        PresetSection(title: "STARTER PATCHES", presets: starters, store: store)
                    }
                    if !genres.isEmpty {
                        PresetSection(title: "GENRE PATCHES", presets: genres, store: store)
                    }
                    if starters.isEmpty && genres.isEmpty {
                        Text("No matching presets")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                            .padding(.vertical, 11)
                            .padding(.leading, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.visible)
            .defaultScrollAnchor(.top)
            .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 10) {
                Rectangle().fill(Theme.border).frame(height: 1)
                Text("SIGNALS")
                    .font(Theme.mono(10, .semibold)).tracking(1.1)
                    .foregroundStyle(Theme.muted)
                SignalLegend()
                Spacer().frame(height: 4)
                Button {
                    store.showHelp = true
                } label: {
                    Label("Patching Guide", systemImage: "questionmark.circle")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                }
                .buttonStyle(.plain)
                .help("Show signal routing and keyboard shortcuts")
            }
            .padding(.horizontal, 4)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 14)
        .frame(width: 209)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.sidebar)
        .overlay(alignment: .trailing) { Rectangle().fill(Theme.border).frame(width: 1) }
    }

    private func matches(_ preset: FactoryPatch) -> Bool {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || preset.rawValue.localizedStandardContains(query) ||
            preset.detail.localizedStandardContains(query)
    }
}

private struct PresetSection: View {
    let title: String
    let presets: [FactoryPatch]
    let store: RackStore

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(Theme.mono(10, .semibold)).tracking(1.2)
                .foregroundStyle(Theme.muted)
                .padding(.leading, 4)
                .padding(.bottom, 3)
                .accessibilityAddTraits(.isHeader)
            ForEach(presets) { preset in
                PresetRow(preset: preset, selected: store.factory == preset) { store.load(preset) }
            }
        }
    }
}
