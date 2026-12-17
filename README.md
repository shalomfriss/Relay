# Relay


Relay is a native macOS modular synthesizer with an AudioKit audio engine and a patchable, sample-by-sample signal graph. The rack includes 27 module types, a live oscilloscope and stereo meters, five starter racks, and twelve genre patches.

Open [Relay.xcodeproj](Relay.xcodeproj) in Xcode 16 or later and run the **Relay** scheme. The app targets macOS 15 or later. Xcode resolves AudioKit through Swift Package Manager.

## Play

1. Open **Copper Current** and press **Space** or click **Play**. **Night Bloom** and **Drifting Circuit** are also clocked patches.
2. Load **Direct Lead** to play with the on-screen keyboard, an external MIDI controller, or the computer keyboard. Use **A–K** and the corresponding black-key shortcuts to play. Use **Z** and **X** to change octaves.
3. Use **Add Module** or **⌘L** to browse modules. The upper jack row is for inputs and the lower row is for outputs. Click both jacks or drag between them to patch. A right-click opens cable and module options.
4. Drag a module by its header to arrange it in the rack. Drop it in an open bay or onto another module. Connected cables follow the module, and the layout is saved with the patch.
5. Drag a knob to adjust it, hold **Shift** for finer control, or double-click to reset it. In the sequencer, drag a step to change pitch and click it to toggle its gate.
6. Use **⌘S** and **⌘O** to save and load patch files. Relay also restores the last active rack automatically.

## Build a sound from a description

Click **Build a Sound** or press **⇧⌘B**, describe a patch, then click **Build Patch**. Try “A dark dubstep bass at 140 BPM in F minor with a 5 Hz wobble.” The generated rack is editable and can be saved like any other patch. Use **⌘Z** to return to the prior rack.

Relay uses the on-device Apple Intelligence model when it is available. A local sound builder handles common synth terms, genres, and exact settings on other Macs. Prompts stay on the Mac.

## Genre patches

Search the Patch Library by preset name or genre. Press **Play** to hear the sequence. On the drum machine, click a step to toggle a hit and Shift-click to add an accent.

| Patch | Sound |
| --- | --- |
| Sub Pressure | Half-time dubstep with a modulated band-pass bass |
| Reese Runner | Neuro drum and bass with detuned saws and broken drums |
| Glass Breaks | Liquid drum and bass with plucked chords |
| Heavy Breaks | Big beat with clipped bass and syncopated drums |
| Dusty Loop | Boom bap with a saturated bass and plucked keys |
| 808 After Hours | Trap with a synthesized pitch-dropped sub |
| Warm Floor | Deep house with offbeat minor chords |
| Acid Relay | Acid techno with a resonant sixteenth-note bassline |
| Prism Lift | Uplifting trance with saw arpeggios and tempo-synced delay |
| Two-Step Signal | UK garage with skippy drums and plucked stabs |
| Machine Funk | Electro with pulse bass and machine drums |
| Palm Mute | Industrial metal with distorted modeled strings and double-kick patterns |

## Modules

| Category | Modules |
| --- | --- |
| Sources | Four-wave VCO, noise, drum machine, plucked string |
| Modulation | LFO, ADSR, sample and hold, slew, envelope follower |
| Timing and pitch | Master clock, clock divider, eight-step sequencer, quantizer |
| Processing | Multimode filter, VCA, ring modulator |
| Utilities | Four-channel mixer, attenuverter/offset, buffered multiple, gate logic, comparator |
| Effects | Stereo delay, stereo reverb, drive/wavefolder |
| I/O and analysis | MIDI to CV, oscilloscope, stereo output |

Pitch uses 1 V/oct with C4 at 0 V. Audio and CV can cross-patch. Gates route to gate inputs. One output can feed several destinations, and an input accepts one cable. A feedback loop includes a one-sample delay on each connection that reads from a later module in the render order. The rack supports up to 48 instances.

## Verify

```sh
xcodebuild -project Relay.xcodeproj -scheme Relay -destination 'platform=macOS' test
```

The tests render factory patches and custom graphs through AudioKit. They also cover pitch and gate timing, live rerouting, MIDI delivery, and patch persistence.
