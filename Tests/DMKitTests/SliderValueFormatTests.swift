import Foundation
import Testing
@testable import DMKit

@Suite("Slider value format")
struct SliderValueFormatTests {
    private let english = Locale(identifier: "en_US")
    private let german = Locale(identifier: "de_DE")
    private let exposure = SliderValueFormat(fractionDigits: 1, isSigned: true, unit: .stops, step: 0.1)

    @Test func proportionReadsAsHundreds() {
        let format = SliderValueFormat.proportion(in: -1...1)
        #expect(format.text(for: -0.45, locale: english) == "−45" || format.text(for: -0.45, locale: english) == "-45")
        #expect(format.text(for: 0.3, locale: english) == "+30")
        #expect(SliderValueFormat.proportion(in: 0...1).text(for: 0.3, locale: english) == "30")
    }

    @Test func zeroIsNeverNegativeOrSigned() {
        let format = SliderValueFormat.proportion(in: -1...1)
        #expect(format.displayedValue(-0.001) == 0)
        #expect(format.text(for: -0.001, locale: english) == "0")
    }

    @Test func unitsAttachAsDesigned() {
        #expect(SliderValueFormat.percent.text(for: 1, locale: english) == "100%")
        #expect(exposure.text(for: 0.3, locale: english) == "+0.3 EV")
        #expect(SliderValueFormat(unit: .degrees).text(for: 45, locale: english) == "45°")
    }

    @Test func accessibilitySpellsOutTheUnit() {
        #expect(SliderValueFormat.percent.accessibilityText(for: 0.5, locale: english) == "50 percent")
    }

    @Test func editingTextHasNoPlusOrUnit() {
        #expect(exposure.editingText(for: 0.3, locale: english) == "0.3")
    }

    @Test(arguments: [
        ("45", 0.45),
        ("+45", 0.45),
        ("-45", -0.45),
        ("\u{2212}45", -0.45),
        (" 12 ", 0.12),
        ("250", 1),
        ("-250", -1)
    ])
    func parsesAndClampsTypedValues(text: String, expected: Double) throws {
        let value = try #require(SliderValueFormat.proportion(in: -1...1).storedValue(from: text, in: -1...1, locale: english))
        #expect(abs(value - expected) < 1e-9)
    }

    @Test func parsesUnitSpellings() throws {
        #expect(try #require(exposure.storedValue(from: "+0.5 EV", in: -2...2, locale: english)) == 0.5)
        #expect(try #require(exposure.storedValue(from: "1 stop", in: -2...2, locale: english)) == 1)
        #expect(try #require(SliderValueFormat.percent.storedValue(from: "80%", in: 0...1, locale: english)) == 0.8)
    }

    @Test func parsesTheLocaleDecimalSeparator() throws {
        #expect(try #require(exposure.storedValue(from: "0,5", in: -2...2, locale: german)) == 0.5)
    }

    @Test(arguments: ["", "abc", "1.2.3", "nan", "inf"])
    func rejectsNonNumbers(text: String) {
        #expect(exposure.storedValue(from: text, in: -2...2, locale: english) == nil)
    }

    @Test func steppingMovesTheReadoutByWholeSteps() {
        let format = SliderValueFormat.proportion(in: 0...1)
        #expect(abs(format.stepped(0.304, by: 1, in: 0...1) - 0.31) < 1e-9)
        #expect(abs(format.stepped(0.304, by: -10, in: 0...1) - 0.20) < 1e-9)
        #expect(format.stepped(0.99, by: 10, in: 0...1) == 1)
        #expect(abs(exposure.stepped(0.04, by: 1, in: -2...2) - 0.1) < 1e-9)
    }

    @Test func snappingRoundsToTheNearestStep() {
        #expect(abs(SliderValueFormat.proportion(in: 0...1).snapped(0.456, in: 0...1) - 0.46) < 1e-9)
    }

    @Test func fractionAlongTheRange() {
        #expect(SliderValueFormat.fraction(of: 0, in: -1...1) == 0.5)
        #expect(SliderValueFormat.fraction(of: 5, in: 0...1) == 1)
        #expect(SliderValueFormat.fraction(of: 3, in: 3...3) == 0)
    }
}

@Suite("Slider change")
struct SliderChangeTests {
    @Test func resetsNameTheirStep() {
        #expect(InspectorSlider.Change.reset.undoActionName(for: "Exposure") == "Reset Exposure")
        #expect(InspectorSlider.Change.reset.isReset)
    }

    @Test(arguments: [InspectorSlider.Change.drag, .nudge, .typed, .adjust])
    func otherChangesAreChanges(change: InspectorSlider.Change) {
        #expect(change.undoActionName(for: "Exposure") == "Change Exposure")
        #expect(!change.isReset)
    }
}
