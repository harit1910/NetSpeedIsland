import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var monitor: NetworkSpeedMonitor

    private var downFormatted: SpeedFormatter.FormattedValue {
        SpeedFormatter.format(monitor.isOffline ? 0 : monitor.downloadBytesPerSec, unit: monitor.unit)
    }

    private var upFormatted: SpeedFormatter.FormattedValue {
        SpeedFormatter.format(monitor.isOffline ? 0 : monitor.uploadBytesPerSec, unit: monitor.unit)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statusHeader
                    liveCards
                    sparklineCard
                    controlsCard
                    sessionStatsCard
                    noteCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("NetSpeed")
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
            Text(monitor.connectionType)
                .font(.subheadline.weight(.semibold))
            Spacer()
            if monitor.isActivityRunning {
                Label("Island On", systemImage: "dot.radiowaves.left.and.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.14), in: Capsule())
            } else {
                Text("Island Off")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill), in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var statusColor: Color {
        if monitor.isOffline { return .orange }
        if monitor.isPaused { return .yellow }
        return .green
    }

    private var liveCards: some View {
        HStack(spacing: 12) {
            SpeedCard(
                title: "Download",
                symbol: "arrow.down",
                accent: .green,
                value: downFormatted.number,
                unit: downFormatted.unit,
                peak: SpeedFormatter.format(monitor.peakDownloadBytesPerSec, unit: monitor.unit)
            )
            SpeedCard(
                title: "Upload",
                symbol: "arrow.up",
                accent: .cyan,
                value: upFormatted.number,
                unit: upFormatted.unit,
                peak: SpeedFormatter.format(monitor.peakUploadBytesPerSec, unit: monitor.unit)
            )
        }
    }

    private var sparklineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Live Throughput (30s)")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                HStack(spacing: 10) {
                    Label("Down", systemImage: "circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.green)
                    Label("Up", systemImage: "circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.cyan)
                }
            }

            DualSparkline(downValues: monitor.historyDown, upValues: monitor.historyUp)
                .frame(height: 86)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var controlsCard: some View {
        VStack(spacing: 12) {
            Button {
                monitor.toggleActivity()
            } label: {
                HStack {
                    Image(systemName: monitor.isActivityRunning ? "stop.circle.fill" : "play.circle.fill")
                    Text(monitor.isActivityRunning ? "Stop Dynamic Island" : "Start Dynamic Island")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(monitor.isActivityRunning ? .red : .green)

            HStack(spacing: 10) {
                Button {
                    monitor.togglePause()
                } label: {
                    Label(monitor.isPaused ? "Resume" : "Pause", systemImage: monitor.isPaused ? "play.fill" : "pause.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    monitor.runBurstTest()
                } label: {
                    Label(monitor.isRunningBurst ? "Testing…" : "Speed Burst", systemImage: "bolt.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(monitor.isRunningBurst || monitor.isOffline)

                Button {
                    monitor.resetSession()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Reset session totals")
            }

            Picker("Speed Unit", selection: $monitor.unit) {
                ForEach(SpeedUnit.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Text(monitor.statusMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var sessionStatsCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Session Downloaded")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(SpeedFormatter.formatTotalBytes(monitor.totalDownloadBytes))
                    .font(.headline.monospacedDigit())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().frame(height: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text("Session Uploaded")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(SpeedFormatter.formatTotalBytes(monitor.totalUploadBytes))
                    .font(.headline.monospacedDigit())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var noteCard: some View {
        Text("iOS pauses regular app timers shortly after entering the background. While NetSpeed is open (or briefly after switching apps), the Dynamic Island updates every second using your device's real Wi-Fi & cellular counters.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct SpeedCard: View {
    let title: String
    let symbol: String
    let accent: Color
    let value: String
    let unit: String
    let peak: SpeedFormatter.FormattedValue

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(title, systemImage: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
                Spacer()
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(unit)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text("Peak \(peak.number) \(peak.unit)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct DualSparkline: View {
    let downValues: [Double]
    let upValues: [Double]

    var body: some View {
        GeometryReader { geo in
            let maxVal = max(1024.0, (downValues + upValues).max() ?? 1024.0) * 1.15
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.tertiarySystemFill).opacity(0.45))
                seriesPath(values: upValues, maxVal: maxVal, size: geo.size)
                    .stroke(Color.cyan, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                seriesPath(values: downValues, maxVal: maxVal, size: geo.size)
                    .stroke(Color.green, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            }
        }
    }

    private func seriesPath(values: [Double], maxVal: Double, size: CGSize) -> Path {
        Path { path in
            guard values.count > 1 else { return }
            let stepX = size.width / CGFloat(values.count - 1)
            for (index, val) in values.enumerated() {
                let x = CGFloat(index) * stepX
                let normalized = CGFloat(min(1, max(0, val / maxVal)))
                let y = size.height - 6 - normalized * (size.height - 12)
                if index == 0 {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
        }
    }
}
