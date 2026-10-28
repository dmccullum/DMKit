import SwiftUI

/// Shared measurements, in points.
nonisolated public enum DMLayout {
    /// Settings panes: `Form` with `.formStyle(.grouped)` at this width, sized to their content.
    public static let settingsWidth: CGFloat = 500
    /// Padding around the inspector's scrolling content.
    public static let inspectorPadding: CGFloat = 14
    /// Space between inspector cards.
    public static let inspectorSpacing: CGFloat = 12
    /// Padding inside an inspector card.
    public static let cardPadding = EdgeInsets(top: 12, leading: 14, bottom: 14, trailing: 14)
    /// Space between a card's header and its controls, and between controls.
    public static let cardSpacing: CGFloat = 12
    /// Space between a floating capsule and the edge of the content it floats over.
    public static let overlayMargin: CGFloat = 16
}
