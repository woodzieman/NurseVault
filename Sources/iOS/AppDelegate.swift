#if os(iOS)
import UIKit
import NurseVaultLLM

/// iOS application delegate — exists solely for the background URLSession
/// contract (pause/resume corrective action, see LIFECYCLE_FMEA.md F-PR-1).
///
/// `ModelDownloader` runs transfers in a background session with
/// `sessionSendsLaunchEvents = true`, so the OS relaunches the app when a
/// part finishes after the app was terminated. On that relaunch iOS calls
/// `handleEventsForBackgroundURLSession`; the app must recreate a session
/// with the same identifier, let the events be delivered, and call the
/// completion handler — otherwise the buffered events (including the
/// `didFinishDownloadingTo` that moves completed pieces into place) are
/// dropped and the OS may suppress future delivery for the session.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        guard identifier == ModelDownloader.backgroundSessionIdentifier else {
            completionHandler()
            return
        }
        ModelDownloader.handleBackgroundSessionRelaunch(completionHandler: completionHandler)
    }
}
#endif