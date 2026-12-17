import Foundation

enum ModuleGroup: String, CaseIterable, Identifiable {
    case source = "Sources"
    case modulation = "Modulation"
    case timing = "Timing & pitch"
    case processing = "Processing"
    case utility = "Utilities"
    case effects = "Effects"
    case interface = "I/O & analysis"

    var id: Self { self }
}

enum SignalKind: String, Codable {
    case audio = "Audio"
    case cv = "CV"
    case gate = "Gate"

    func connects(to other: Self) -> Bool {
        self == other || (self != .gate && other != .gate)
    }
}

struct PortSpec {
    let name: String
    let signal: SignalKind

    static func audio(_ name: String) -> Self { Self(name: name, signal: .audio) }
    static func cv(_ name: String) -> Self { Self(name: name, signal: .cv) }
    static func gate(_ name: String) -> Self { Self(name: name, signal: .gate) }
}

struct ParameterSpec {
    let name: String
    let range: ClosedRange<Double>
    let initial: Double
    var unit = ""
    var exponential = false
    var integral = false
    var options: [String] = []
    var smooth: Bool { !integral && options.isEmpty }

    static func knob(_ name: String, _ range: ClosedRange<Double>, _ initial: Double,
                     _ unit: String = "", log: Bool = false) -> Self {
        Self(name: name, range: range, initial: initial, unit: unit, exponential: log)
    }

    static func integer(_ name: String, _ range: ClosedRange<Double>, _ initial: Double,
                        _ unit: String = "") -> Self {
        Self(name: name, range: range, initial: initial, unit: unit, integral: true)
    }

    static func choice(_ name: String, _ options: [String], _ initial: Double = 0) -> Self {
        Self(name: name, range: 0...Double(options.count - 1), initial: initial,
             integral: true, options: options)
    }

    func clamp(_ value: Double) -> Double {
        guard value.isFinite else { return initial }
        let clipped = min(max(value, range.lowerBound), range.upperBound)
        return integral ? clipped.rounded() : clipped
    }

    func position(_ value: Double) -> Double {
        let value = clamp(value)
        if exponential {
            return log(value / range.lowerBound) / log(range.upperBound / range.lowerBound)
        }
        return (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    func value(at position: Double) -> Double {
        let fraction = min(max(position, 0), 1)
        if exponential {
            return clamp(range.lowerBound * pow(range.upperBound / range.lowerBound, fraction))
        }
        return clamp(range.lowerBound + fraction * (range.upperBound - range.lowerBound))
    }

    func display(_ value: Double) -> String {
        let value = clamp(value)
        if !options.isEmpty { return options[Int(value)] }
        if unit == "%" {
            return (value * 100).formatted(.number.precision(.fractionLength(0))) + "%"
        }
        if unit == "s", value < 1 {
            return (value * 1_000).formatted(.number.precision(.fractionLength(0))) + " ms"
        }
        if unit == "Hz", value >= 1000 {
            return (value / 1000).formatted(.number.precision(.fractionLength(1))) + " kHz"
        }
        let fractionDigits = integral || (unit == "Hz" && value >= 10) ? 0 : 2
        return value.formatted(.number.precision(.fractionLength(0...fractionDigits))) +
            (unit.isEmpty ? "" : " " + unit)
    }
}

struct ModuleSpec {
    let name: String
    let code: String
    let group: ModuleGroup
    let description: String
    var inputs: [PortSpec] = []
    var outputs: [PortSpec] = []
    var parameters: [ParameterSpec] = []
    var width: Int = 1

    var smoothMask: Int32 {
        parameters.enumerated().reduce(0) { mask, entry in
            entry.element.smooth ? mask | (1 << entry.offset) : mask
        }
    }
}
