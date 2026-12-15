import Foundation

/// Línea de telemetría. Sin `-tfTelemetry` la app no llama a esto.
public struct TelemetrySample: Equatable {
    public var date: String
    public var event: String
    public var footprintBytes: UInt64
    public var availableBytes: UInt64
    public var thermal: Int
    public var decodeTokPerSec: Double?
    public var cacheMB: Int
    public var contextTokens: Int

    public init(
        date: String,
        event: String,
        footprintBytes: UInt64,
        availableBytes: UInt64,
        thermal: Int,
        decodeTokPerSec: Double?,
        cacheMB: Int,
        contextTokens: Int
    ) {
        self.date = date
        self.event = event
        self.footprintBytes = footprintBytes
        self.availableBytes = availableBytes
        self.thermal = thermal
        self.decodeTokPerSec = decodeTokPerSec
        self.cacheMB = cacheMB
        self.contextTokens = contextTokens
    }
}

public struct TelemetrySummary: Equatable {
    public var count: Int
    public var peakFootprintBytes: UInt64
    public var minAvailableBytes: UInt64

    public init(count: Int, peakFootprintBytes: UInt64, minAvailableBytes: UInt64) {
        self.count = count
        self.peakFootprintBytes = peakFootprintBytes
        self.minAvailableBytes = minAvailableBytes
    }
}

public enum TelemetryLog {
    public static let events = ["load", "generation", "idle"]

    public static func enabled(arguments: [String]) -> Bool {
        arguments.contains("-tfTelemetry")
    }

    /// Headless autochat leaves the system message unset. Priming then fails with
    /// Qwen4ScratchFull and the reply dies (`Qwen4EngineFailed`).
    public static func primeBeforeReply(autochat: Bool) -> Bool {
        !autochat
    }

    /// `Documents/telemetry/2026-12-15.jsonl`
    public static func fileName(for date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date) + ".jsonl"
    }

    /// Un objeto JSON, sin salto de línea. `decodeTokPerSec` solo si hay generación.
    public static func line(_ sample: TelemetrySample) -> String {
        var fields = [
            "\"date\":\"\(escaped(sample.date))\"",
            "\"event\":\"\(escaped(sample.event))\"",
            "\"footprintBytes\":\(sample.footprintBytes)",
            "\"availableBytes\":\(sample.availableBytes)",
            "\"thermal\":\(sample.thermal)",
            "\"cacheMB\":\(sample.cacheMB)",
            "\"contextTokens\":\(sample.contextTokens)",
        ]
        if sample.event == "generation", let tok = sample.decodeTokPerSec {
            fields.append("\"decodeTokPerSec\":\(tokText(tok))")
        }
        return "{" + fields.joined(separator: ",") + "}"
    }

    public static func summary(jsonl: String) -> TelemetrySummary {
        var count = 0
        var peak: UInt64 = 0
        var minAvailable: UInt64 = .max
        for raw in jsonl.split(whereSeparator: \.isNewline) {
            guard let data = String(raw).data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else { continue }
            count += 1
            let footprint = uint(obj["footprintBytes"])
            let available = uint(obj["availableBytes"])
            if footprint > peak { peak = footprint }
            if available < minAvailable { minAvailable = available }
        }
        if count == 0 { return TelemetrySummary(count: 0, peakFootprintBytes: 0, minAvailableBytes: 0) }
        return TelemetrySummary(count: count, peakFootprintBytes: peak, minAvailableBytes: minAvailable)
    }

    private static func uint(_ value: Any?) -> UInt64 {
        if let n = value as? UInt64 { return n }
        if let n = value as? Int { return UInt64(n) }
        if let n = value as? NSNumber { return n.uint64Value }
        return 0
    }

    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }

    private static func tokText(_ value: Double) -> String {
        String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value)
    }
}
