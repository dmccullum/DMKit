import AppKit
import Observation
import SwiftUI

/// Edit › Undo and Redo, titled for what they'll do (“Undo Change Drive Color”),
/// as in every AppKit app; SwiftUI's own items keep the bare titles. The titles
/// come from the key window's undo manager, so name each step with
/// `UndoManager.setActionName(_:)` and they follow.
public struct UndoCommands: Commands {
    private let state = UndoMenuState.shared

    public init() {}

    public var body: some Commands {
        CommandGroup(replacing: .undoRedo) {
            Button(state.undoTitle) { NSApp.sendAction(Selector(("undo:")), to: nil, from: nil) }
                .keyboardShortcut("z")
                .disabled(!state.canUndo)
            Button(state.redoTitle) { NSApp.sendAction(Selector(("redo:")), to: nil, from: nil) }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!state.canRedo)
        }
    }
}

/// The key window's undo manager, re-read whenever any undo manager or the key window changes.
@Observable final class UndoMenuState {
    static let shared = UndoMenuState()

    private(set) var undoTitle = "Undo"
    private(set) var redoTitle = "Redo"
    private(set) var canUndo = false
    private(set) var canRedo = false

    private init() {
        let names: [Notification.Name] = [
            .NSUndoManagerCheckpoint,
            .NSUndoManagerDidCloseUndoGroup,
            .NSUndoManagerDidUndoChange,
            .NSUndoManagerDidRedoChange,
            NSWindow.didBecomeKeyNotification,
            NSWindow.didBecomeMainNotification,
            NSWindow.willCloseNotification,
            NSApplication.didBecomeActiveNotification
        ]
        for name in names {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { notification in
                // A closing window is still key until it has gone, so look again afterwards.
                let deferred = notification.name == NSWindow.willCloseNotification
                MainActor.assumeIsolated {
                    if deferred {
                        DispatchQueue.main.async { UndoMenuState.shared.refresh() }
                    } else {
                        UndoMenuState.shared.refresh()
                    }
                }
            }
        }
    }

    private func refresh() {
        let window = NSApp.keyWindow ?? NSApp.mainWindow
        let manager = window?.firstResponder?.undoManager ?? window?.undoManager
        // Assign only changes, so the menu bar isn't rebuilt on every checkpoint.
        let undo = manager?.undoMenuItemTitle ?? "Undo"
        let redo = manager?.redoMenuItemTitle ?? "Redo"
        if undo != undoTitle { undoTitle = undo }
        if redo != redoTitle { redoTitle = redo }
        if (manager?.canUndo ?? false) != canUndo { canUndo.toggle() }
        if (manager?.canRedo ?? false) != canRedo { canRedo.toggle() }
    }
}
