import Combine
import Sparkle
import SwiftUI

/// The app's one Sparkle updater. It starts on first use and then checks on the schedule
/// the app's Info.plist sets (`SUFeedURL`, `SUPublicEDKey`, `SUEnableAutomaticChecks`,
/// `SUScheduledCheckInterval`, `SUAutomaticallyUpdate`).
public final class AppUpdater {
    public static let shared = AppUpdater()

    /// Sparkle's controller: the standard update window with release notes and an Install button.
    public let controller = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    private init() {}

    public var updater: SPUUpdater { controller.updater }

    /// Shows the update window, or “You’re up to date”.
    public func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}

/// Adds “Check for Updates…” to the app menu, right after “About <App>” (F16).
/// Put it in the main scene's `.commands` after `AboutCommands()`. Creating it starts the
/// updater, so scheduled checks run from launch.
public struct UpdateCommands: Commands {
    public init() {
        _ = AppUpdater.shared
    }

    public var body: some Commands {
        CommandGroup(after: .appInfo) {
            CheckForUpdatesButton(updater: AppUpdater.shared.updater)
        }
    }
}

/// “Check for Updates…”, disabled while a check is already running.
public struct CheckForUpdatesButton: View {
    private let updater: SPUUpdater
    @State private var canCheck = true

    public init(updater: SPUUpdater = AppUpdater.shared.updater) {
        self.updater = updater
    }

    public var body: some View {
        Button("Check for Updates…") {
            updater.checkForUpdates()
        }
        .disabled(!canCheck)
        .onReceive(updater.publisher(for: \.canCheckForUpdates).receive(on: RunLoop.main)) {
            canCheck = $0
        }
    }
}
