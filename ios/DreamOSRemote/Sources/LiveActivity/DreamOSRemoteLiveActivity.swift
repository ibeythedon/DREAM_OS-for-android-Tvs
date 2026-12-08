import ActivityKit
import SwiftUI
import WidgetKit

@main
struct DreamOSRemoteLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        DreamOSRemoteLiveActivity()
    }
}

struct DreamOSRemoteLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DreamOSRemoteAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "appletv.fill")
                    .foregroundStyle(Color(red: 0.72, green: 0.83, blue: 1))
                VStack(alignment: .leading, spacing: 3) {
                    Text(context.attributes.tvName).font(.headline).lineLimit(1)
                    Text(context.state.connected ? context.state.application : "TV unavailable")
                        .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                Label("\(context.state.volume)", systemImage: "speaker.wave.2.fill")
                    .font(.subheadline.monospacedDigit())
            }
            .padding(.horizontal, 16)
            .activityBackgroundTint(Color(red: 0.035, green: 0.055, blue: 0.085))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "appletv.fill").foregroundStyle(.blue)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Label("\(context.state.volume)", systemImage: "speaker.wave.2.fill")
                        .font(.subheadline.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.tvName).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Circle().fill(context.state.connected ? .green : .red).frame(width: 7, height: 7)
                        Text(context.state.connected ? context.state.application : "TV unavailable")
                            .font(.subheadline).lineLimit(1)
                        Spacer()
                        if context.state.maxVolume > 0 {
                            Text("\(context.state.volume) / \(context.state.maxVolume)")
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "appletv.fill")
            } compactTrailing: {
                Text("\(context.state.volume)").font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: "appletv.fill")
            }
            .widgetURL(URL(string: "dreamosremote://remote"))
            .keylineTint(Color(red: 0.72, green: 0.83, blue: 1))
        }
    }
}
