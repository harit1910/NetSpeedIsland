import ActivityKit
import Foundation

public enum SpeedUnit: String, Codable, Hashable, CaseIterable, Identifiable {
    case mbps = "Mbps"
    case mbs = "MB/s"
    case auto = "Auto"

    public var id: String { rawValue }
}

public struct NetSpeedAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Current download speed in bytes per second.
        public var downloadBytesPerSec: Double
        /// Current upload speed in bytes per second.
        public var uploadBytesPerSec: Double
        /// Session peak download speed in bytes per second.
        public var peakDownloadBytesPerSec: Double
        /// Session peak upload speed in bytes per second.
        public var peakUploadBytesPerSec: Double
        /// Total session bytes downloaded.
        public var totalDownloadBytes: UInt64
        /// Total session bytes uploaded.
        public var totalUploadBytes: UInt64
        /// Active connection label ("Wi-Fi", "Cellular", or "Offline").
        public var connectionType: String
        /// True when internet connectivity is currently unavailable.
        public var isOffline: Bool
        /// True when live polling is paused by the user.
        public var isPaused: Bool
        /// Display unit selected inside the app.
        public var unit: SpeedUnit
        /// Timestamp of the last sample.
        public var updatedAt: Date

        public init(
            downloadBytesPerSec: Double = 0,
            uploadBytesPerSec: Double = 0,
            peakDownloadBytesPerSec: Double = 0,
            peakUploadBytesPerSec: Double = 0,
            totalDownloadBytes: UInt64 = 0,
            totalUploadBytes: UInt64 = 0,
            connectionType: String = "Wi-Fi",
            isOffline: Bool = false,
            isPaused: Bool = false,
            unit: SpeedUnit = .auto,
            updatedAt: Date = Date()
        ) {
            self.downloadBytesPerSec = downloadBytesPerSec
            self.uploadBytesPerSec = uploadBytesPerSec
            self.peakDownloadBytesPerSec = peakDownloadBytesPerSec
            self.peakUploadBytesPerSec = peakUploadBytesPerSec
            self.totalDownloadBytes = totalDownloadBytes
            self.totalUploadBytes = totalUploadBytes
            self.connectionType = connectionType
            self.isOffline = isOffline
            self.isPaused = isPaused
            self.unit = unit
            self.updatedAt = updatedAt
        }
    }

    /// Friendly label shown in the Activity metadata.
    public var sessionName: String

    public init(sessionName: String = "NetSpeed") {
        self.sessionName = sessionName
    }
}

public enum SpeedFormatter {
    public struct FormattedValue {
        public let number: String
        public let unit: String
        public let compact: String
    }

    public static func format(_ bytesPerSec: Double, unit: SpeedUnit) -> FormattedValue {
        let clamped = max(0, bytesPerSec)

        switch unit {
        case .mbps:
            let mbps = (clamped * 8.0) / 1_000_000.0
            let num = mbps >= 100 ? String(format: "%.0f", mbps) : String(format: "%.1f", mbps)
            return FormattedValue(number: num, unit: "Mbps", compact: "\(num)")
        case .mbs:
            let mbs = clamped / 1_048_576.0
            let num = mbs >= 100 ? String(format: "%.0f", mbs) : String(format: "%.1f", mbs)
            return FormattedValue(number: num, unit: "MB/s", compact: "\(num)")
        case .auto:
            if clamped < 1_024 {
                let num = String(format: "%.0f", clamped)
                return FormattedValue(number: num, unit: "B/s", compact: "\(num)B")
            } else if clamped < 1_048_576 {
                let kb = clamped / 1_024.0
                let num = kb >= 100 ? String(format: "%.0f", kb) : String(format: "%.1f", kb)
                return FormattedValue(number: num, unit: "KB/s", compact: "\(num)K")
            } else if clamped < 1_073_741_824 {
                let mb = clamped / 1_048_576.0
                let num = mb >= 100 ? String(format: "%.0f", mb) : String(format: "%.1f", mb)
                return FormattedValue(number: num, unit: "MB/s", compact: "\(num)M")
            } else {
                let gb = clamped / 1_073_741_824.0
                let num = String(format: "%.2f", gb)
                return FormattedValue(number: num, unit: "GB/s", compact: "\(num)G")
            }
        }
    }

    public static func formatTotalBytes(_ bytes: UInt64) -> String {
        let value = Double(bytes)
        if value >= 1_073_741_824 {
            return String(format: "%.2f GB", value / 1_073_741_824.0)
        } else if value >= 1_048_576 {
            return String(format: "%.1f MB", value / 1_048_576.0)
        } else if value >= 1_024 {
            return String(format: "%.0f KB", value / 1_024.0)
        } else {
            return "\(bytes) B"
        }
    }
}
