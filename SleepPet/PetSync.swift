import Foundation
import WatchConnectivity

/// Copies the saved pet from the watch to the user's own iPhone. Nothing goes through a server.
/// The system keeps only the newest copy and delivers it when both devices are in reach.
@MainActor
final class PetSync: NSObject {
    private static let key = "pet"
    private var latest: Data?
    private var onReceive: ((Data) -> Void)?

    func start(onReceive: ((Data) -> Void)? = nil) {
        guard WCSession.isSupported() else { return }
        self.onReceive = onReceive
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func send(_ data: Data) {
        latest = data
        push()
    }

    private func push() {
        guard let latest, WCSession.default.activationState == .activated else { return }
        // Fails while the iPhone app isn't installed; it's sent again the next time Dozy opens.
        try? WCSession.default.updateApplicationContext([Self.key: latest])
    }

    private func receive(_ data: Data?) {
        if let data { onReceive?(data) }
    }
}

extension PetSync: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState,
                             error: Error?) {
        let data = session.receivedApplicationContext["pet"] as? Data
        Task { @MainActor in
            push()
            receive(data)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        let data = context["pet"] as? Data
        Task { @MainActor in receive(data) }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// Happens when the user switches to another watch.
    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
    #else
    nonisolated func sessionCompanionAppInstalledDidChange(_ session: WCSession) {
        Task { @MainActor in push() }
    }
    #endif
}
