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
                    VStack(spacing: 8) {
                        HStack {
                            Label("Volume", systemImage: "speaker.wave.2.fill")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(context.state.volume) / \(max(context.state.maxVolume, 1))")
                                .font(.caption.monospacedDigit().weight(.semibold))
                        }
                        if #available(iOS 17.0, *) {
                            HStack(spacing: 4) {
                                ForEach(0...10, id: \.self) { step in
                                    let maxVolume = max(context.state.maxVolume, 1)
                                    let target = Int((Double(maxVolume) * Double(step) / 10).rounded())
                                    Button(intent: WebmoteVolumeIntent(level: target)) {
                                        Capsule()
                                            .fill(target > 0 && target <= context.state.volume ? Color.white : Color.white.opacity(0.15))
                                            .frame(height: 8)
                                            .frame(maxWidth: .infinity, minHeight: 28)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!context.state.connected)
                                    .accessibilityLabel("Set volume to \(step * 10) percent")
                                }
                            }
                        }
                        Text(context.state.connected ? context.state.application : "TV unavailable")
                            .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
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
