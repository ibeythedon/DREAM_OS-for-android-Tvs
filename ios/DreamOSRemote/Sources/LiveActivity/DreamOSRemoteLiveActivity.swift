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
                    HStack(spacing: 10) {
                        if #available(iOS 17.0, *) {
                            Button(intent: WebmoteVolumeIntent(delta: -1)) {
                                Image(systemName: "minus")
                                    .font(.system(size: 15, weight: .semibold))
                                    .frame(width: 42, height: 38)
                                    .background(Color.white.opacity(0.1), in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(!context.state.connected)
                            .accessibilityLabel("Volume down")
                        }
                        VStack(spacing: 2) {
                            Label("\(context.state.volume)", systemImage: "speaker.wave.2.fill")
                                .font(.subheadline.monospacedDigit())
                            Text(context.state.connected ? context.state.application : "TV unavailable")
                                .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        if #available(iOS 17.0, *) {
                            Button(intent: WebmoteVolumeIntent(delta: 1)) {
                                Image(systemName: "plus")
                                    .font(.system(size: 15, weight: .semibold))
                                    .frame(width: 42, height: 38)
                                    .background(Color.white.opacity(0.1), in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(!context.state.connected)
                            .accessibilityLabel("Volume up")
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
