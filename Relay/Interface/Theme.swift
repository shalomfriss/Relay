import SwiftUI

enum Theme {
    static let background = Color(rgb: 0x151310)
    static let bar = Color(rgb: 0x25211D)
    static let sidebar = Color(rgb: 0x221E19)
    static let border = Color(rgb: 0x4B4034)
    static let text = Color(rgb: 0xF5E1BD)
    static let secondary = Color(rgb: 0xD1B898)
    static let muted = Color(rgb: 0xAC967E)
    static let copper = Color(rgb: 0xF4AB61)
    static let ink = Color(rgb: 0x180F09)
    static let mint = Color(rgb: 0xAAE0B0)
    static let screen = Color(rgb: 0x111611)
    static let brass = Color(rgb: 0xD2AC7B)
    static let lilac = Color(rgb: 0xC7AAC9)

    static func mono(_ size: CGFloat = 11, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    init(rgb: UInt32) {
        self.init(red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

extension CableColor {
    var paint: Color {
        switch self {
        case .copper: Theme.copper
        case .aqua: Color(rgb: 0x65B6B6)
        case .lilac: Theme.lilac
        case .ochre: Color(rgb: 0xDFBB70)
        case .rose: Color(rgb: 0xE28490)
        case .ivory: Color(rgb: 0xDCD2BC)
        }
    }

    var label: String { rawValue.capitalized }
}

extension ModuleGroup {
    var ink: Color {
        switch self {
        case .source: Theme.copper
        case .modulation: Color(rgb: 0xAFCABA)
        case .timing: Color(rgb: 0xD5BC88)
        case .processing: Color(rgb: 0xEBB68E)
        case .utility: Color(rgb: 0xBAC9CA)
        case .effects: Color(rgb: 0xC4B4E2)
        case .interface: Color(rgb: 0xB3D0C7)
        }
    }

    var panel: (Color, Color) {
        switch self {
        case .source: (Color(rgb: 0x3A3027), Color(rgb: 0x241B15))
        case .modulation: (Color(rgb: 0x33312A), Color(rgb: 0x221F1B))
        case .timing: (Color(rgb: 0x363126), Color(rgb: 0x232017))
        case .processing: (Color(rgb: 0x39302A), Color(rgb: 0x251E19))
        case .utility: (Color(rgb: 0x34312B), Color(rgb: 0x24211D))
        case .effects: (Color(rgb: 0x36302F), Color(rgb: 0x211C1D))
        case .interface: (Color(rgb: 0x32332A), Color(rgb: 0x21241D))
        }
    }

    var icon: String {
        switch self {
        case .source: "waveform"
        case .modulation: "waveform.path"
        case .timing: "metronome"
        case .processing: "line.3.horizontal.decrease"
        case .utility: "point.3.connected.trianglepath.dotted"
        case .effects: "sparkle"
        case .interface: "cable.connector"
        }
    }
}
