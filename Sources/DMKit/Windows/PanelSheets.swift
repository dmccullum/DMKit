import AppKit

extension NSSavePanel {
    /// Shows the panel as a sheet on `window` (on top of the sheet it already
    /// shows, if any), or app-modally when there's no window to attach to.
    /// Works for `NSOpenPanel` too.
    ///
    /// ```swift
    /// let panel = NSOpenPanel()
    /// panel.allowedContentTypes = [.movie]
    /// guard await panel.present(in: window) == .OK, let url = panel.url else { return }
    /// ```
    public func present(in window: NSWindow?) async -> NSApplication.ModalResponse {
        guard var target = window else {
            return runModal()
        }
        // A sheet asked for while another is up waits behind it, so attach to the top one.
        while let sheet = target.attachedSheet {
            target = sheet
        }
        return await beginSheetModal(for: target)
    }
}
