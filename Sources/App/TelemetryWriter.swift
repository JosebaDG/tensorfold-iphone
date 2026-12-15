import Foundation

/// Escribe `Documents/telemetry/<fecha>.jsonl` cada 2 s. Sin `-tfTelemetry` no se crea.
final class TelemetryWriter {
    private var event = "idle"
    private var decodeTokPerSec: Double?
    private var cacheMB = 0
    private var contextTokens = 0
    private var timer: Timer?
    private let queue = DispatchQueue(label: "tensorfold.telemetry")
    private let url: URL

    static func startIfRequested(cacheMB: Int, contextTokens: Int) -> TelemetryWriter? {
        guard TelemetryLog.enabled(arguments: ProcessInfo.processInfo.arguments) else { return nil }
        let writer = TelemetryWriter()
        writer.cacheMB = cacheMB
        writer.contextTokens = contextTokens
        writer.writeNow()
        writer.timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak writer] _ in
            writer?.writeNow()
        }
        return writer
    }

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("telemetry", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent(TelemetryLog.fileName(for: Date()))
    }

    func flush() {
        queue.sync {}
    }

    func update(event: String, cacheMB: Int, contextTokens: Int, decodeTokPerSec: Double? = nil) {
        self.event = event
        self.cacheMB = cacheMB
        self.contextTokens = contextTokens
        self.decodeTokPerSec = decodeTokPerSec
        writeNow()
    }

    private func writeNow() {
        let footprint = EngineMemory.footprint().now
        let available = EngineMemory.availableBytes()
        let sample = TelemetrySample(
            date: ISO8601DateFormatter().string(from: Date()),
            event: event,
            footprintBytes: footprint,
            availableBytes: available,
            thermal: ProcessInfo.processInfo.thermalState.rawValue,
            decodeTokPerSec: decodeTokPerSec,
            cacheMB: cacheMB,
            contextTokens: contextTokens
        )
        let line = TelemetryLog.line(sample) + "\n"
        let target = url
        queue.async {
            guard let data = line.data(using: .utf8) else { return }
            if FileManager.default.fileExists(atPath: target.path),
               let handle = try? FileHandle(forWritingTo: target) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
            } else {
                try? data.write(to: target)
            }
        }
    }
}
