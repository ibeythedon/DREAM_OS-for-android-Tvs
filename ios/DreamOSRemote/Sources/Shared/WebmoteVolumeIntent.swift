import ActivityKit
import AppIntents
import Foundation

@available(iOS 17.0, *)
struct WebmoteVolumeIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Change TV volume"
    @Parameter(title: "Direction")
    var delta: Int
    @Parameter(title: "Volume level")
    var level: Int

    init() {
        delta = 1
        level = -1
    }

    init(delta: Int) {
        self.delta = delta
        level = -1
    }

    init(level: Int) {
        delta = 0
        self.level = level
    }

    func perform() async throws -> some IntentResult {
        guard let connection = TVConnectionStore.load() else {
            throw VolumeIntentError.notPaired
        }

        var command: URLRequest
        if level >= 0 {
            command = URLRequest(url: endpoint("/api/volume", base: connection.baseURL))
            command.httpBody = try JSONSerialization.data(withJSONObject: ["level": level])
        } else {
            guard delta == -1 || delta == 1 else { throw VolumeIntentError.commandFailed }
            command = URLRequest(url: endpoint("/api/key", base: connection.baseURL))
            let key = delta > 0 ? "vol_up" : "vol_down"
            command.httpBody = try JSONSerialization.data(withJSONObject: ["key": key])
        }
        command.httpMethod = "POST"
        command.timeoutInterval = 5
        command.setValue("application/json", forHTTPHeaderField: "Content-Type")
        command.setValue(connection.key, forHTTPHeaderField: "X-Webmote-Key")

        let (_, commandResponse) = try await URLSession.shared.data(for: command)
        guard (commandResponse as? HTTPURLResponse)?.statusCode == 200 else {
            throw VolumeIntentError.commandFailed
        }

        var statusRequest = URLRequest(url: endpoint("/api/status", base: connection.baseURL))
        statusRequest.timeoutInterval = 5
        statusRequest.setValue(connection.key, forHTTPHeaderField: "X-Webmote-Key")
        let (statusData, statusResponse) = try await URLSession.shared.data(for: statusRequest)
        guard (statusResponse as? HTTPURLResponse)?.statusCode == 200,
              let status = try JSONSerialization.jsonObject(with: statusData) as? [String: Any] else {
            throw VolumeIntentError.statusUnavailable
        }

        let volume = max(0, status["volume"] as? Int ?? 0)
        let maxVolume = max(0, status["max"] as? Int ?? 0)
        let application = status["app"] as? String ?? "Connected"
        let state = DreamOSRemoteAttributes.ContentState(
            application: application,
            volume: volume,
            maxVolume: maxVolume,
            connected: true
        )
        if let activity = Activity<DreamOSRemoteAttributes>.activities.first {
            await activity.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(30)))
        }
        return .result()
    }

    private func endpoint(_ path: String, base: URL) -> URL {
        URL(string: path, relativeTo: base)?.absoluteURL ?? base.appendingPathComponent(path)
    }
}

private enum VolumeIntentError: Error, LocalizedError {
    case notPaired
    case commandFailed
    case statusUnavailable

    var errorDescription: String? {
        switch self {
        case .notPaired: return "Pair the remote with your TV first."
        case .commandFailed: return "The TV didn't accept the volume command."
        case .statusUnavailable: return "The TV volume couldn't be read."
        }
    }
}
