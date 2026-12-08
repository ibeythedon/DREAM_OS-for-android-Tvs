import ActivityKit

struct DreamOSRemoteAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var application: String
        var volume: Int
        var maxVolume: Int
        var connected: Bool
    }

    var tvName: String
}
