import SwiftUI

struct ModuleLibrary: View {
    let store: RackStore
    @Environment(\.dismiss) private var dismiss
    @FocusState private var searching: Bool
    @State private var query = ""
    @State private var selected: ModuleGroup?

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Module Library").font(.system(size: 27, weight: .semibold))
                    Text("\(ModuleKind.allCases.count) module types")
                        .font(.system(size: 12)).foregroundStyle(Theme.secondary)
                }
                Spacer()
                Button("Done", action: { dismiss() }).buttonStyle(RackControlStyle())
                    .keyboardShortcut(.cancelAction)
            }
            TextField("Search modules or signals", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($searching)
                .padding(10)
                .background(.black.opacity(0.26), in: .rect(cornerRadius: 6))
                .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.border) }

            HStack(spacing: 6) {
                Button("All") { selected = nil }
                    .buttonStyle(RackControlStyle(selected: selected == nil))
                ForEach(ModuleGroup.allCases) { group in
                    Button(group.rawValue) { selected = group }
                        .buttonStyle(RackControlStyle(selected: selected == group))
                }
            }

            let filtered = results
            if filtered.isEmpty {
                ContentUnavailableView.search(text: query)
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                              spacing: 8) {
                        ForEach(filtered) { kind in
                            ModuleLibraryRow(kind: kind) {
                                store.add(kind)
                                dismiss()
                            }
                            .disabled(store.patch.modules.count >= RelayModuleLimit)
                        }
                    }
                    .padding(.trailing, 2)
                }
            }
        }
        .padding(22)
        .frame(width: 735, height: 555)
        .background(Theme.bar)
        .foregroundStyle(Theme.text)
        .defaultFocus($searching, true)
    }

    private var results: [ModuleKind] {
        ModuleKind.allCases.filter { kind in
            let spec = kind.spec
            let matches = query.isEmpty || [spec.name, spec.code, spec.group.rawValue, spec.description]
                .contains { $0.localizedStandardContains(query) }
            return (selected == nil || selected == spec.group) && matches
        }
    }
}

private struct ModuleLibraryRow: View {
    let kind: ModuleKind
    let add: () -> Void
    @State private var hovering = false

    var body: some View {
        let spec = kind.spec
        Button(action: add) {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: spec.group.icon)
                    .font(.system(size: 14))
                    .foregroundStyle(spec.group.ink)
                    .frame(width: 33, height: 33)
                    .background(spec.group.ink.opacity(0.10), in: .rect(cornerRadius: 6))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(spec.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Text(spec.code)
                            .font(Theme.mono(9, .semibold))
                            .foregroundStyle(spec.group.ink)
                    }
                    Text(spec.description)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "plus").font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(hovering ? Theme.copper : Theme.muted)
                    .accessibilityHidden(true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .topLeading)
            .background(Color.white.opacity(hovering ? 0.065 : 0.03), in: .rect(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(hovering ? Theme.copper.opacity(0.4) : Theme.border) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel("Add \(spec.name)")
        .accessibilityHint(spec.description)
    }
}
