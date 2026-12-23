import ActivityKit
import Darwin
import Foundation
import Network
import UIKit

@MainActor
final class NetworkSpeedMonitor: ObservableObject {
    @Published var downloadBytesPerSec: Double = 0
    @Published var uploadBytesPerSec: Double = 0
    @Published var peakDownloadBytesPerSec: Double = 0
    @Published var peakUploadBytesPerSec: Double = 0
    @Published var totalDownloadBytes: UInt64 = 0
    @Published var totalUploadBytes: UInt64 = 0
    @Published var connectionType: String = "Wi-Fi"
    @Published var isOffline: Bool = false
    @Published var isActivityRunning: Bool = false
    @Published var isPaused: Bool = false
    @Published var unit: SpeedUnit = .auto {
        didSet {
            Task { await pushLiveActivityUpdate() }
        }
    }
    @Published var statusMessage: String = "Tap Start to display live speed in the Dynamic Island."
    @Published var historyDown: [Double] = Array(repeating: 0, count: 30)
    @Published var historyUp: [Double] = Array(repeating: 0, count: 30)
    @Published var isRunningBurst: Bool = false

    private var activity: Activity<NetSpeedAttributes>?
    nonisolated(unsafe) private var pollingTask: Task<Void, Never>?
    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "com.example.netspeedisland.path")
    private var lastSample: (rx: UInt64, tx: UInt64, time: TimeInterval)?
    private var backgroundTaskID: UIBackgroundTaskIdentifier = .invalid
    private var burstTask: Task<Void, Never>?

    init() {
        startPathMonitoring()
        reattachExistingActivity()
        startPollingLoop()
    }

    deinit {
        pollingTask?.cancel()
        pathMonitor.cancel()
    }

    // MARK: - Live Activity Lifecycle

    func toggleActivity() {
        if isActivityRunning {
            stopLiveActivity()
        } else {
            startLiveActivity()
        }
    }

    func startLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusMessage = "Live Activities are disabled. Enable them in Settings → NetSpeed → Live Activities."
            return
        }

        // End any stale activities from a previous run first.
        for existing in Activity<NetSpeedAttributes>.activities {
            Task { await existing.end(nil, dismissalPolicy: .immediate) }
        }

        isPaused = false
        let attributes = NetSpeedAttributes(sessionName: "NetSpeed")
        let initialState = makeContentState()
        let content = ActivityContent(
            state: initialState,
            staleDate: Date().addingTimeInterval(15)
        )

        do {
            activity = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            isActivityRunning = true
            statusMessage = "Active in Dynamic Island. Leave the app or lock your iPhone to view it."
        } catch {
            statusMessage = "Could not start Live Activity: \(error.localizedDescription)"
        }
    }

    func stopLiveActivity() {
        isActivityRunning = false
        isPaused = false
        endBackgroundTaskIfNeeded()
        statusMessage = "Stopped."

        let current = activity
        activity = nil
        Task {
            await current?.end(nil, dismissalPolicy: .immediate)
            for existing in Activity<NetSpeedAttributes>.activities {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    func togglePause() {
        isPaused.toggle()
        statusMessage = isPaused ? "Paused." : (isActivityRunning ? "Live updates resumed." : "Monitoring active.")
        if !isPaused {
            lastSample = nil
        }
        Task { await pushLiveActivityUpdate() }
    }

    func resetSession() {
        peakDownloadBytesPerSec = 0
        peakUploadBytesPerSec = 0
        totalDownloadBytes = 0
        totalUploadBytes = 0
        historyDown = Array(repeating: 0, count: 30)
        historyUp = Array(repeating: 0, count: 30)
        lastSample = nil
        Task { await pushLiveActivityUpdate() }
    }

    func runBurstTest() {
        guard !isRunningBurst else { return }
        isRunningBurst = true
        statusMessage = "Running 4-second download burst to verify Dynamic Island updates…"

        burstTask?.cancel()
        burstTask = Task {
            let endTime = Date().addingTimeInterval(4.0)
            while Date() < endTime && !Task.isCancelled {
                // Public Cloudflare speed test endpoint (small 2 MB chunks; discards bytes in memory).
                guard let url = URL(string: "https://speed.cloudflare.com/__down?bytes=2000000") else { break }
                var request = URLRequest(url: url)
                request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
                request.timeoutInterval = 5
                _ = try? await URLSession.shared.data(for: request)
            }
            await MainActor.run {
                self.isRunningBurst = false
                if self.isActivityRunning {
                    self.statusMessage = "Burst finished. Active in Dynamic Island."
                } else {
                    self.statusMessage = "Burst finished."
                }
            }
        }
    }

    func handleAppBecameActive() {
        endBackgroundTaskIfNeeded()
        lastSample = nil
        reattachExistingActivity()
        if pollingTask == nil || pollingTask?.isCancelled == true {
            startPollingLoop()
        }
        Task { await pushLiveActivityUpdate() }
    }

    func handleAppEnteredBackground() {
        guard isActivityRunning else { return }
        // Request iOS's allowed short background grace window so the Dynamic Island keeps updating
        // for a few moments after you swipe to the Home Screen.
        endBackgroundTaskIfNeeded()
        backgroundTaskID = UIApplication.shared.beginBackgroundTask(withName: "NetSpeedLiveUpdate") { [weak self] in
            Task { @MainActor in
                self?.endBackgroundTaskIfNeeded()
            }
        }
    }

    private func endBackgroundTaskIfNeeded() {
        if backgroundTaskID != .invalid {
            UIApplication.shared.endBackgroundTask(backgroundTaskID)
            backgroundTaskID = .invalid
        }
    }

    private func reattachExistingActivity() {
        if let existing = Activity<NetSpeedAttributes>.activities.first {
            activity = existing
            isActivityRunning = true
        } else {
            activity = nil
            isActivityRunning = false
        }
    }

    // MARK: - Network Path & BSD Interface Polling

    private func startPathMonitoring() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                guard let self = self else { return }
                if path.status != .satisfied {
                    self.isOffline = true
                    self.connectionType = "Offline"
                } else {
                    self.isOffline = false
                    if path.usesInterfaceType(.wifi) {
                        self.connectionType = "Wi-Fi"
                    } else if path.usesInterfaceType(.cellular) {
                        self.connectionType = "Cellular"
                    } else if path.usesInterfaceType(.wiredEthernet) {
                        self.connectionType = "Ethernet"
                    } else {
                        self.connectionType = "Connected"
                    }
                }
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    private func startPollingLoop() {
        pollingTask?.cancel()
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.sampleThroughput()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    private func sampleThroughput() {
        guard !isPaused else { return }

        let now = Date().timeIntervalSinceReferenceDate
        let counters = Self.readInterfaceBytes()

        guard let prev = lastSample else {
            lastSample = (rx: counters.rx, tx: counters.tx, time: now)
            return
        }

        let elapsed = max(0.25, now - prev.time)
        let deltaRX = Self.counterDelta(new: counters.rx, old: prev.rx)
        let deltaTX = Self.counterDelta(new: counters.tx, old: prev.tx)

        lastSample = (rx: counters.rx, tx: counters.tx, time: now)

        // Ignore huge artificial spikes after sleep/resume (> 5 GB/s).
        let maxReasonableRate = 5.0 * 1_073_741_824.0
        let rawDown = Double(deltaRX) / elapsed
        let rawUp = Double(deltaTX) / elapsed

        guard rawDown <= maxReasonableRate && rawUp <= maxReasonableRate else {
            return
        }

        // Light smoothing for readable Dynamic Island digits.
        downloadBytesPerSec = downloadBytesPerSec * 0.25 + rawDown * 0.75
        uploadBytesPerSec = uploadBytesPerSec * 0.25 + rawUp * 0.75

        if downloadBytesPerSec < 80 { downloadBytesPerSec = 0 }
        if uploadBytesPerSec < 80 { uploadBytesPerSec = 0 }

        if downloadBytesPerSec > peakDownloadBytesPerSec {
            peakDownloadBytesPerSec = downloadBytesPerSec
        }
        if uploadBytesPerSec > peakUploadBytesPerSec {
            peakUploadBytesPerSec = uploadBytesPerSec
        }

        totalDownloadBytes &+= deltaRX
        totalUploadBytes &+= deltaTX

        historyDown.append(downloadBytesPerSec)
        if historyDown.count > 30 { historyDown.removeFirst() }
        historyUp.append(uploadBytesPerSec)
        if historyUp.count > 30 { historyUp.removeFirst() }

        if isActivityRunning {
            Task { await pushLiveActivityUpdate() }
        }
    }

    private func makeContentState() -> NetSpeedAttributes.ContentState {
        NetSpeedAttributes.ContentState(
            downloadBytesPerSec: isOffline ? 0 : downloadBytesPerSec,
            uploadBytesPerSec: isOffline ? 0 : uploadBytesPerSec,
            peakDownloadBytesPerSec: peakDownloadBytesPerSec,
            peakUploadBytesPerSec: peakUploadBytesPerSec,
            totalDownloadBytes: totalDownloadBytes,
            totalUploadBytes: totalUploadBytes,
            connectionType: connectionType,
            isOffline: isOffline,
            isPaused: isPaused,
            unit: unit,
            updatedAt: Date()
        )
    }

    private func pushLiveActivityUpdate() async {
        guard let activity = activity else { return }
        let state = makeContentState()
        let content = ActivityContent(
            state: state,
            staleDate: isPaused ? nil : Date().addingTimeInterval(15)
        )
        await activity.update(content)
    }

    // MARK: - Low-level getifaddrs byte counters

    /// Reads cumulative RX/TX bytes across Wi-Fi (`en*`) and Cellular (`pdp_ip*`) interfaces.
    private static func readInterfaceBytes() -> (rx: UInt64, tx: UInt64) {
        var ifaddrPointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPointer) == 0, let first = ifaddrPointer else {
            return (0, 0)
        }
        defer { freeifaddrs(ifaddrPointer) }

        var totalRX: UInt64 = 0
        var totalTX: UInt64 = 0

        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let interface = current.pointee
            let name = String(cString: interface.ifa_name)

            if let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK),
               name.hasPrefix("en") || name.hasPrefix("pdp_ip") {
                if let rawData = interface.ifa_data {
                    let data = rawData.assumingMemoryBound(to: if_data.self).pointee
                    totalRX &+= UInt64(data.ifi_ibytes)
                    totalTX &+= UInt64(data.ifi_obytes)
                }
            }
            cursor = interface.ifa_next
        }

        return (totalRX, totalTX)
    }

    /// Handles 32-bit `if_data` counter wraparound cleanly.
    private static func counterDelta(new: UInt64, old: UInt64) -> UInt64 {
        if new >= old {
            return new - old
        }
        let wrap = UInt64(UInt32.max)
        if old <= wrap {
            return (wrap - old) + new + 1
        }
        return 0
    }
}
