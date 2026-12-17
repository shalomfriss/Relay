import SwiftUI

struct PatchingGuide: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Patching Guide").font(.system(size: 25, weight: .semibold))
                Spacer()
                Button("Done", action: { dismiss() })
                    .buttonStyle(RackControlStyle())
                    .keyboardShortcut(.cancelAction)
            }
            guide("Start with sound", "Load Copper Current and press Play or Space. For live playing, load Direct Lead and use the piano, A–K, or a connected MIDI device.")
            guide("Arrange the rack", "Drag the top of a module to a new slot. Cables stay plugged in. You can leave gaps and move modules across shelves.")
            guide("Connect jacks", "A module’s upper jack row is for inputs. Its lower row is for outputs. Drag between jacks, or click each end. Right-click a jack to unplug or recolor its cables.")
            guide("Route signals", "Audio and CV can cross-patch. Gates connect to gate jacks. Pitch uses 1 V/oct with C4 at 0 V. An empty right input on the stereo output copies the left signal.")
            guide("Shape a pattern", "Drag a knob to change its value, hold Shift for finer control, or double-click to reset it. Drag a sequencer step to tune it and click to toggle its gate. On the drum machine, click a step to toggle it or Shift-click to accent the hit.")
            guide("Save your rack", "Relay restores your latest rack on launch. Use ⌘S to save a patch file and ⌘O to open one.")
        }
        .padding(23)
        .frame(width: 505)
        .background(Theme.bar)
        .foregroundStyle(Theme.text)
    }

    private func guide(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.copper)
            Text(text).font(.system(size: 13)).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
