import ActivityKit
import SwiftUI
import WidgetKit

struct NetSpeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NetSpeedAttributes.self) { context in
            // Lock Screen / Notification Center banner view
            LockScreenNetSpeedView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.86))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let down = SpeedFormatter.format(state.downloadBytesPerSec, unit: state.unit)
            let up = SpeedFormatter.format(state.uploadBytesPerSec, unit: state.unit)
            let peakDown = SpeedFormatter.format(state.peakDownloadBytesPerSec, unit: state.unit)
            let peakUp = SpeedFormatter.format(state.peakUploadBytesPerSec, unit: state.unit)

            return DynamicIsland {
                // Expanded presentation (long-press / expand Dynamic Island)
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down")
                                .font(.caption2.bold())
                                .foregroundStyle(state.isOffline ? .orange : .green)
                            Text("Download")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(state.isOffline ? "--" : down.number)
                                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(down.unit)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack(spacing: 4) {
                            Text("Upload")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                            Image(systemName: "arrow.up")
                                .font(.caption2.bold())
                                .foregroundStyle(state.isOffline ? .orange : .cyan)
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(state.isOffline ? "--" : up.number)
                                .font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(up.unit)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    HStack(spacing: 5) {
                        Image(systemName: connectionSymbol(for: state))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(state.isOffline ? .orange : (state.isPaused ? .yellow : .green))
                        Text(statusLabel(for: state))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("Peak ↓ \(peakDown.number)\(state.unit == .auto ? " \(peakDown.unit)" : "") · ↑ \(peakUp.number) \(peakUp.unit)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer()
                        Text("Total \(SpeedFormatter.formatTotalBytes(state.totalDownloadBytes + state.totalUploadBytes))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            } compactLeading: {
                // Left side of compact Dynamic Island pill
                HStack(spacing: 2) {
                    Image(systemName: state.isOffline ? "wifi.slash" : "arrow.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(state.isOffline ? .orange : .green)
                    Text(state.isOffline ? "--" : down.compact)
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.75)
                }
                .padding(.leading, 2)
            } compactTrailing: {
                // Right side of compact Dynamic Island pill
                HStack(spacing: 2) {
                    Text(state.isOffline ? "--" : up.compact)
                        .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.cyan)
                        .minimumScaleFactor(0.75)
                    Image(systemName: state.isOffline ? "exclamationmark" : "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(state.isOffline ? .orange : .cyan)
                }
                .padding(.trailing, 2)
            } minimal: {
                // Detached minimal bubble when another Live Activity is active
                let dominantUp = state.uploadBytesPerSec > state.downloadBytesPerSec
                Image(systemName: state.isOffline ? "wifi.slash" : (dominantUp ? "arrow.up" : "arrow.down"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(state.isOffline ? .orange : (dominantUp ? .cyan : .green))
            }
        }
    }

    private func connectionSymbol(for state: NetSpeedAttributes.ContentState) -> String {
        if state.isOffline { return "wifi.slash" }
        if state.isPaused { return "pause.fill" }
        return state.connectionType == "Cellular" ? "antenna.radiowaves.left.and.right" : "wifi"
    }

    private func statusLabel(for state: NetSpeedAttributes.ContentState) -> String {
        if state.isOffline { return "Offline" }
        if state.isPaused { return "Paused" }
        return state.connectionType
    }
}

private struct LockScreenNetSpeedView: View {
    let state: NetSpeedAttributes.ContentState

    var body: some View {
        let down = SpeedFormatter.format(state.downloadBytesPerSec, unit: state.unit)
        let up = SpeedFormatter.format(state.uploadBytesPerSec, unit: state.unit)

        VStack(spacing: 10) {
            HStack {
                Label(state.isOffline ? "Offline" : state.connectionType,
                      systemImage: state.isOffline ? "wifi.slash" : (state.connectionType == "Cellular" ? "antenna.radiowaves.left.and.right" : "wifi"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(state.isOffline ? .orange : .green)
                Spacer()
                Text(state.isPaused ? "Paused" : "Updated \(state.updatedAt, style: .time)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.65))
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("↓ Download")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.green)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(state.isOffline ? "--" : down.number)
                            .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                        Text(down.unit)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()
                    .background(Color.white.opacity(0.2))
                    .frame(height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text("↑ Upload")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.cyan)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(state.isOffline ? "--" : up.number)
                            .font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                        Text(up.unit)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
