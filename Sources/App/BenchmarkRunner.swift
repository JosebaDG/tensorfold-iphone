import Darwin
import Foundation
import os
import UIKit

/// Lo que la pantalla enseña. El trabajo del motor va en segundo plano.
struct BenchUI: @unchecked Sendable {
    var update: (String, String) -> Void
    var line: (String) -> Void
    var idle: (Bool) -> Void
}

struct BenchEnvironment: Sendable {
    var deviceName: String
    var machine: String
    var ios: String
    var sha: String
    var pin: String
    var modelFolder: String
    var modelDir: URL?

    @MainActor
    static func capture(plan: BenchmarkPlan) -> BenchEnvironment {
        let dir = ModelDiscovery.directory(for: .qwen4)
        return BenchEnvironment(
            deviceName: UIDevice.current.name,
            machine: machineIdentifier(),
            ios: UIDevice.current.systemVersion,
            sha: plan.sha.isEmpty ? infoString("TFGitSHA") : plan.sha,
            pin: plan.pin.isEmpty ? infoString("TFEnginePin") : plan.pin,
            modelFolder: dir?.lastPathComponent ?? "",
            modelDir: dir
        )
    }
}

@MainActor
final class BenchmarkRunner: ObservableObject {
    @Published private(set) var headline = "Preparando la medición"
    @Published private(set) var detail = ""
    @Published private(set) var lines: [String] = []
    private var started = false
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "org.example.tensorfold", category: "benchmark")

    func start(_ plan: BenchmarkPlan) {
        guard !started else { return }
        started = true
        UIApplication.shared.isIdleTimerDisabled = true
        let env = BenchEnvironment.capture(plan: plan)
        let ui = BenchUI(
            update: { [weak self] headline, detail in
                DispatchQueue.main.async {
                    self?.headline = headline
                    self?.detail = detail
                }
            },
            line: { [weak self] text in
                DispatchQueue.main.async { self?.lines.append(text) }
            },
            idle: { on in
                DispatchQueue.main.async { UIApplication.shared.isIdleTimerDisabled = on }
            }
        )
        let oslog = log
        DispatchQueue.global(qos: .userInitiated).async {
            BenchmarkRun(plan: plan, env: env, ui: ui, oslog: oslog).execute()
        }
    }
}

/// Recorre las combinaciones con el mismo motor que el chat: abrir, preparar, generar y cerrar.
/// La caché pedida no pasa por el tope en vivo: si no cabe, tiene que verse el jetsam.
private final class BenchmarkRun: @unchecked Sendable {
    let plan: BenchmarkPlan
    let env: BenchEnvironment
    let ui: BenchUI
    let oslog: Logger

    /// La pregunta es fija para que las combinaciones se puedan comparar.
    static let measurePrompt = "Explica en español, en un solo párrafo y sin listas, qué hace un teléfono móvil desde que se enciende hasta que muestra la pantalla de inicio. Sigue hasta completar unas doscientas palabras."
    static let warmupPrompt = "Responde solo: hola."
    static let warmupTokens = 16

    init(plan: BenchmarkPlan, env: BenchEnvironment, ui: BenchUI, oslog: Logger) {
        self.plan = plan
        self.env = env
        self.ui = ui
        self.oslog = oslog
    }

    func execute() {
        let file: BenchLog
        do {
            file = try BenchLog.open(reset: plan.reset)
        } catch {
            ui.update("No se pudo escribir el resultado", error.localizedDescription)
            ui.idle(false)
            return
        }

        guard let dir = env.modelDir else {
            file.write(common(extra: ["status": "error", "error": "no hay modelo en Documentos"]))
            file.write(common(extra: ["status": "done"]))
            ui.update("No hay modelo", "La carpeta del modelo tiene que estar en Documentos")
            ui.idle(false)
            return
        }

        let phase1IDs = Set(plan.combos.map(\.id))
        let initial = file.text()
        var scores = BenchmarkPlan.scores(jsonl: initial, comboIDs: phase1IDs, runID: plan.runID)
        let already = BenchmarkPlan.settledComboIDs(jsonl: initial, runID: plan.runID)
        let pending = plan.combos.filter { !already.contains($0.id) && !plan.skips($0) }
        note("medición \(plan.combos.count) combinaciones, \(pending.count) pendientes")

        for (index, combo) in pending.enumerated() {
            ui.update(
                "Cargando caché de expertos \(combo.cacheMB) MB",
                "Ventana \(combo.contextTokens) · modo \(combo.modeName) · \(index + 1) de \(pending.count)"
            )
            if let score = measure(combo, dir: dir, file: file) {
                scores.append(score)
            }
        }

        if !plan.followUpContexts.isEmpty, let best = BenchmarkPlan.bestCache(scores) {
            let fast = plan.combos.first?.fast ?? true
            let more = BenchmarkPlan.followUpCombos(cacheMB: best, contexts: plan.followUpContexts, fast: fast)
            let done = BenchmarkPlan.settledComboIDs(jsonl: file.text(), runID: plan.runID)
            let rest = more.filter { !done.contains($0.id) && !plan.skips($0) }
            for combo in rest {
                ui.update(
                    "Ventana \(combo.contextTokens) con la mejor caché (\(best) MB)",
                    "Modo \(combo.modeName)"
                )
                _ = measure(combo, dir: dir, file: file)
            }
        }

        file.write(common(extra: ["status": "done"]))
        note("medición terminada")
        ui.update("Medición terminada", "Los resultados están en Documentos/benchmark/results.jsonl")
        ui.idle(false)
    }

    /// Carga, calienta con una generación corta y mide otra, con la temperatura en 0.
    /// El calentamiento se descarta con un reinicio para que la medida empiece en una conversación limpia.
    private func measure(_ combo: BenchCombo, dir: URL, file: BenchLog) -> BenchScore? {
        file.write(common(extra: comboFields(combo).merging(["status": "start"]) { _, new in new }))
        note("start \(combo.id)")
        forceFast(combo.fast)

        let sampler = FootprintSampler()
        sampler.start()
        let engine = EngineFactory.make(.qwen4)
        defer { engine.close() }

        let config = EngineConfig(modelDir: dir, contextTokens: combo.contextTokens, cacheMB: combo.cacheMB)
        let loadStats: TurnStats
        do {
            if combo.fast, FastMode.experts(in: dir) == .writeTwoBitFile {
                ui.update(
                    "Preparando el modo rápido",
                    "La primera carga escribe el archivo de expertos. Solo ocurre una vez."
                )
            }
            loadStats = try engine.load(config: config)
            _ = engine.prime()
            ui.update("Calentando", "Caché de expertos \(combo.cacheMB) MB · ventana \(combo.contextTokens)")
            _ = engine.generate(prompt: Self.warmupPrompt, maxTokens: Self.warmupTokens, temperature: 0) { _ in false }
            try engine.reset()
            _ = engine.prime()
        } catch {
            let mem = sampler.finish()
            file.write(common(extra: comboFields(combo).merging([
                "status": "error",
                "error": "la carga falló: \(error.localizedDescription)",
                "peakMB": mb(mem.peak),
                "minAvailableMB": mb(mem.minAvailable),
                "peakBytes": Int(mem.peak),
                "minAvailableBytes": Int(mem.minAvailable),
            ]) { _, new in new }))
            note("error \(combo.id) \(error.localizedDescription)")
            ui.line("\(combo.cacheMB) MB · ventana \(combo.contextTokens) · error")
            Thread.sleep(forTimeInterval: 1)
            return nil
        }

        ui.update(
            "Midiendo \(plan.tokens) tokens",
            "Caché de expertos \(combo.cacheMB) MB · ventana \(combo.contextTokens) · modo \(combo.modeName)"
        )
        let stats = engine.generate(prompt: Self.measurePrompt, maxTokens: plan.tokens, temperature: 0) { _ in false }
        let mem = sampler.finish()
        var fields = comboFields(combo)
        fields["loadS"] = loadStats.loadSeconds
        fields["decodeTokS"] = stats.decodeTokPerSec
        fields["prefillTokS"] = stats.prefillTokPerSec
        fields["peakMB"] = mb(mem.peak)
        fields["minAvailableMB"] = mb(mem.minAvailable)
        fields["peakBytes"] = Int(mem.peak)
        fields["minAvailableBytes"] = Int(mem.minAvailable)
        fields["generatedTokens"] = stats.generatedTokens
        fields["promptTokens"] = stats.promptTokens
        if stats.rc != 0 || stats.generatedTokens == 0 {
            fields["status"] = "error"
            fields["error"] = stats.errorName.isEmpty ? "sin tokens" : stats.errorName
            file.write(common(extra: fields))
            note("error \(combo.id) \(stats.errorName)")
            ui.line(String(format: "%d MB · ventana %d · error %@", combo.cacheMB, combo.contextTokens, stats.errorName))
            Thread.sleep(forTimeInterval: 1)
            return nil
        }
        fields["status"] = "ok"
        file.write(common(extra: fields))
        note(String(format: "ok %@ decode %.2f pico %d MB", combo.id, stats.decodeTokPerSec, mb(mem.peak)))
        ui.line(String(
            format: "%d MB · ventana %d · %.1f tok/s · pico %d MB",
            combo.cacheMB, combo.contextTokens, stats.decodeTokPerSec, mb(mem.peak)
        ))
        Thread.sleep(forTimeInterval: 1)
        return BenchScore(cacheMB: combo.cacheMB, decodeTokS: stats.decodeTokPerSec, peakBytes: mem.peak)
    }

    /// El modo rápido vive en el dominio de argumentos: vale para esta ejecución y no se guarda.
    private func forceFast(_ on: Bool) {
        var domain = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        domain[FastMode.defaultsKey] = on ? "YES" : "NO"
        UserDefaults.standard.setVolatileDomain(domain, forName: UserDefaults.argumentDomain)
    }

    private func comboFields(_ combo: BenchCombo) -> [String: Any] {
        [
            "combo": combo.id,
            "cacheMB": combo.cacheMB,
            "contextTokens": combo.contextTokens,
            "fast": combo.fast,
            "mode": combo.modeName,
        ]
    }

    private func common(extra: [String: Any]) -> [String: Any] {
        var fields: [String: Any] = [
            "device": env.deviceName,
            "machine": env.machine,
            "ios": env.ios,
            "sha": env.sha,
            "enginePin": env.pin,
            "lowPower": ProcessInfo.processInfo.isLowPowerModeEnabled,
            "thermal": ProcessInfo.processInfo.thermalState.rawValue,
            "model": "Qwen4-35B-A3B-NVFP4",
            "modelFolder": env.modelFolder,
        ]
        if !plan.runID.isEmpty { fields["run"] = plan.runID }
        for (key, value) in extra { fields[key] = value }
        return fields
    }

    private func mb(_ bytes: UInt64) -> Int { Int(bytes / 1_048_576) }

    private func note(_ text: String) {
        print("TF bench \(text)")
        fflush(stdout)
        oslog.info("\(text, privacy: .public)")
    }
}

/// Pico de `phys_footprint` y mínimo de memoria libre, cada 250 ms.
private final class FootprintSampler: @unchecked Sendable {
    private let lock = NSLock()
    private var peak: UInt64 = 0
    private var minAvailable: UInt64 = .max
    private var stop = false

    func start() {
        sample()
        Thread.detachNewThread { [self] in
            while true {
                self.lock.lock()
                let done = self.stop
                self.lock.unlock()
                if done { break }
                Thread.sleep(forTimeInterval: 0.25)
                self.sample()
            }
        }
    }

    func finish() -> (peak: UInt64, minAvailable: UInt64) {
        lock.lock()
        stop = true
        lock.unlock()
        sample()
        lock.lock()
        let result = (peak, minAvailable == .max ? 0 : minAvailable)
        lock.unlock()
        return result
    }

    private func sample() {
        let now = EngineMemory.footprint().now
        let available = EngineMemory.availableBytes()
        lock.lock()
        if now > peak { peak = now }
        if available < minAvailable { minAvailable = available }
        lock.unlock()
    }
}

/// `Documents/benchmark/results.jsonl`, una línea por evento, con fsync antes de seguir.
private final class BenchLog {
    let url: URL
    private let handle: FileHandle

    init(url: URL, handle: FileHandle) {
        self.url = url
        self.handle = handle
    }

    static func open(reset: Bool) throws -> BenchLog {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("benchmark", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("results.jsonl")
        if reset || !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: Data())
        }
        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        return BenchLog(url: url, handle: handle)
    }

    func text() -> String {
        _ = fsync(handle.fileDescriptor)
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    func write(_ fields: [String: Any]) {
        guard JSONSerialization.isValidJSONObject(fields),
              var data = try? JSONSerialization.data(withJSONObject: fields, options: [.sortedKeys]) else { return }
        data.append(0x0A)
        do {
            try handle.write(contentsOf: data)
            _ = fsync(handle.fileDescriptor)
        } catch {
            print("TF bench no se pudo escribir \(error)")
            fflush(stdout)
        }
    }
}

private func machineIdentifier() -> String {
    var system = utsname()
    uname(&system)
    return withUnsafePointer(to: &system.machine) {
        $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
    }
}

private func infoString(_ key: String) -> String {
    let raw = (Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    if raw.isEmpty || raw.contains("$(") { return "" }
    return raw
}
