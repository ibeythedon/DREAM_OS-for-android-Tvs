import ActivityKit
import Combine
import Foundation

@MainActor
final class RemoteActivityManager: ObservableObject {
    private var liveActivity: Activity<DreamOSRemoteAttributes>?

    func update(tvName: String, application: String, volume: Int, maxVolume: Int, connected: Bool) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = DreamOSRemoteAttributes(tvName: tvName)
        let state = DreamOSRemoteAttributes.ContentState(
            application: application,
            volume: max(0, volume),
            maxVolume: max(0, maxVolume),
            connected: connected
        )
        liveActivity = liveActivity ?? Activity<DreamOSRemoteAttributes>.activities.first

        if let liveActivity {
            Task {
                if #available(iOS 16.2, *) {
                    await liveActivity.update(ActivityContent(state: state, staleDate: Date().addingTimeInterval(30)))
                } else {
                    await liveActivity.update(using: state)
                }
            }
            return
        }

        guard connected else { return }
        do {
            if #available(iOS 16.2, *) {
                liveActivity = try Activity.request(
                    attributes: attributes,
                    content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(30)),
                    pushType: nil
                )
            } else {
                liveActivity = try Activity.request(attributes: attributes, contentState: state, pushType: nil)
            }
        } catch {
            // Live Activities may be disabled by the user or restricted by iOS.
        }
    }
}
