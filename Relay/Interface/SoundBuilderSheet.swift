import SwiftUI

struct SoundBuilderSheet: View {
    let store: RackStore
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Bool
    @State private var prompt = ""
    @State private var error: String?
    @State private var request: Task<Void, Never>?

    private let examples: [(String, String)] = [
        ("Dubstep Bass", "A dirty dubstep wobble bass at 140 BPM in F minor. Use a band-pass filter and a tight half-time beat."),
        ("Airy Pad", "An airy, slowly evolving MIDI pad with detuned triangle oscillators, a 700 ms attack and spacious reverb."),
        ("Metal Riff", "A palm-muted metal riff at 165 BPM in E minor. Distorted power chords and double-kick drums.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack(alignment: .center, spacing: 11) {
                Image(systemName: "sparkles")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.copper)
                    .frame(width: 36, height: 36)
                    .background(Theme.copper.opacity(0.12), in: .rect(cornerRadius: 7))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Build a Sound").font(.system(size: 25, weight: .semibold))
                    Text("Describe the sound and Relay will patch it for you.")
                        .font(.system(size: 12)).foregroundStyle(Theme.secondary)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("SOUND DESCRIPTION")
                    .font(Theme.mono(10, .semibold)).tracking(1.05)
                    .foregroundStyle(Theme.copper)
                    .accessibilityHidden(true)
                TextField("Describe a sound, a playing style, or a beat", text: $prompt, axis: .vertical)
                    .lineLimit(4...6)
                    .focused($editing)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .padding(12)
                    .frame(minHeight: 100, alignment: .topLeading)
                    .background(Color.black.opacity(0.62), in: .rect(cornerRadius: 7))
                    .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Theme.copper.opacity(editing ? 0.53 : 0.24)) }
                    .accessibilityLabel("Sound description")
                    .disabled(request != nil)
                    .onChange(of: prompt) {
                        if prompt.count > SoundPrompt.limit { prompt = String(prompt.prefix(SoundPrompt.limit)) }
                        error = nil
                    }
            }

            HStack(spacing: 7) {
                ForEach(examples, id: \.0) { example in
                    Button(example.0) {
                        prompt = example.1
                        editing = true
                    }
                    .buttonStyle(RackControlStyle())
                    .disabled(request != nil)
                }
            }

            if let error {
                Text(error).font(.system(size: 12)).foregroundStyle(Theme.copper)
            }

            Divider().overlay(Theme.border)
            HStack(spacing: 9) {
                if request != nil {
                    ProgressView().controlSize(.small).accessibilityLabel("Building patch")
                    Text("Building patch…").font(.system(size: 11)).foregroundStyle(Theme.secondary)
                } else {
                    Label(SoundGenerator.availableEngine.rawValue, systemImage: "cpu")
                        .font(.system(size: 11)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button("Cancel", action: cancel)
                    .buttonStyle(RackControlStyle())
                    .keyboardShortcut(.cancelAction)
                Button("Build Patch", systemImage: "sparkles", action: build)
                    .buttonStyle(RackControlStyle(prominent: true))
                    .keyboardShortcut(.defaultAction)
                    .disabled(request != nil || prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(23)
        .frame(width: 530)
        .background(Theme.bar)
        .foregroundStyle(Theme.text)
        .defaultFocus($editing, true)
        .onDisappear { request?.cancel() }
    }

    private func cancel() {
        request?.cancel()
        dismiss()
    }

    private func build() {
        let text = prompt
        error = nil
        request = Task {
            do {
                let result = try await SoundGenerator.generate(text)
                try Task.checkCancellation()
                store.installSound(result)
                dismiss()
            } catch is CancellationError {
                return
            } catch {
                self.error = error.localizedDescription
                request = nil
            }
        }
    }
}
