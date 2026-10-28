import Foundation

/// How an `InspectorSlider` value reads. The app keeps its own stored units;
/// people see them the way they'd say them: 0 to 100, ±100 around a neutral
/// center, degrees, stops of exposure.
nonisolated public struct SliderValueFormat: Hashable, Sendable {
    /// The unit after the number.
    public struct Unit: Hashable, Sendable {
        /// Shown after the number, such as “%” or “EV”.
        public var symbol: String
        /// What VoiceOver says instead of the symbol, such as “percent”.
        public var spokenName: String
        /// Every spelling a typed value might carry, removed before parsing.
        public var spellings: [String]
        /// Whether a space separates the number and the symbol.
        public var isSpaced: Bool

        public init(symbol: String, spokenName: String, spellings: [String] = [], isSpaced: Bool = true) {
            self.symbol = symbol
            self.spokenName = spokenName
            self.spellings = spellings.isEmpty && !symbol.isEmpty ? [symbol] : spellings
            self.isSpaced = isSpaced
        }

        public static let none = Unit(symbol: "", spokenName: "")
        public static let percent = Unit(symbol: "%", spokenName: "percent", isSpaced: false)
        public static let degrees = Unit(symbol: "°", spokenName: "degrees", spellings: ["°", "degrees", "deg"], isSpaced: false)
        public static let points = Unit(symbol: "pt", spokenName: "points", spellings: ["pt", "points"])
        public static let stops = Unit(symbol: "EV", spokenName: "EV", spellings: ["EV", "stops", "stop"])
    }

    /// What one stored unit is worth on screen.
    public var scale: Double
    public var fractionDigits: Int
    /// Signed values show “+” as well as “−”, so an offset reads as one.
    public var isSigned: Bool
    public var unit: Unit
    /// One arrow-key press, in displayed units. ⇧ multiplies it by ten.
    public var step: Double

    public init(scale: Double = 1, fractionDigits: Int = 0, isSigned: Bool = false, unit: Unit = .none, step: Double = 1) {
        self.scale = scale
        self.fractionDigits = max(0, fractionDigits)
        self.isSigned = isSigned
        self.unit = unit
        self.step = step
    }

    /// 0…1 reads as 0–100, and −1…1 as −100…+100.
    public static func proportion(in range: ClosedRange<Double>) -> SliderValueFormat {
        SliderValueFormat(scale: 100, isSigned: range.lowerBound < 0)
    }

    /// 0…1 reads as 0%–100%.
    public static let percent = SliderValueFormat(scale: 100, unit: .percent)

    /// The value as it's shown, rounded the same way, and never “−0”.
    public func displayedValue(_ stored: Double) -> Double {
        let factor = pow(10, Double(fractionDigits))
        let rounded = (stored * scale * factor).rounded() / factor
        return rounded == 0 ? 0 : rounded
    }

    /// The readout beside the slider, such as “+0.3 EV”, “−45” or “100%”.
    public func text(for stored: Double, locale: Locale = .current) -> String {
        withUnit(number(for: stored, showsPlus: true, locale: locale), unit.symbol, spaced: unit.isSpaced)
    }

    /// What VoiceOver says, with the unit spelled out.
    public func accessibilityText(for stored: Double, locale: Locale = .current) -> String {
        withUnit(number(for: stored, showsPlus: true, locale: locale), unit.spokenName, spaced: true)
    }

    /// The number alone, as it starts out when typing a value.
    public func editingText(for stored: Double, locale: Locale = .current) -> String {
        number(for: stored, showsPlus: false, locale: locale)
    }

    /// The stored value for something typed, clamped to `range`, or nil when it
    /// isn't a number. Accepts either sign, the unit, and the locale's decimal separator.
    public func storedValue(from text: String, in range: ClosedRange<Double>, locale: Locale = .current) -> Double? {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{2212}", with: "-")
        for spelling in unit.spellings.sorted(by: { $0.count > $1.count }) {
            text = text.replacingOccurrences(of: spelling, with: "", options: .caseInsensitive)
        }
        text = text.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("+") {
            text.removeFirst()
        }
        if let separator = locale.decimalSeparator, separator != "." {
            text = text.replacingOccurrences(of: separator, with: ".")
        }
        guard let displayed = Double(text), displayed.isFinite, scale != 0 else { return nil }
        return Self.clamp(displayed / scale, to: range)
    }

    /// Nudges a value by whole steps from the nearest step it shows, so the
    /// readout moves by exactly `steps` each time.
    public func stepped(_ stored: Double, by steps: Double, in range: ClosedRange<Double>) -> Double {
        guard step > 0, scale != 0 else { return stored }
        let displayed = ((stored * scale / step).rounded() + steps) * step
        return Self.clamp(displayed / scale, to: range)
    }

    /// `stored` rounded to the nearest step, for sliders that snap while dragging.
    public func snapped(_ stored: Double, in range: ClosedRange<Double>) -> Double {
        stepped(stored, by: 0, in: range)
    }

    /// Where `stored` sits along `range`, from 0 to 1.
    public static func fraction(of stored: Double, in range: ClosedRange<Double>) -> Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return clamp((stored - range.lowerBound) / span, to: 0...1)
    }

    private func number(for stored: Double, showsPlus: Bool, locale: Locale) -> String {
        let style = FloatingPointFormatStyle<Double>.number
            .precision(.fractionLength(fractionDigits))
            .grouping(.never)
            .locale(locale)
        let value = displayedValue(stored)
        return isSigned && showsPlus
            ? value.formatted(style.sign(strategy: .always(includingZero: false)))
            : value.formatted(style)
    }

    private func withUnit(_ number: String, _ unitText: String, spaced: Bool) -> String {
        guard !unitText.isEmpty else { return number }
        return spaced ? "\(number) \(unitText)" : number + unitText
    }

    private static func clamp(_ value: Double, to range: ClosedRange<Double>) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
