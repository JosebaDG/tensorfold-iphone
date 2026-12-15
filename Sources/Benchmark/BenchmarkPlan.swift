import Foundation

/// Una combinación de la medición: tamaño de caché de expertos, ventana y modo.
public struct BenchCombo: Equatable, Hashable, Sendable {
    public var cacheMB: Int
    public var contextTokens: Int
    public var fast: Bool

    public init(cacheMB: Int, contextTokens: Int, fast: Bool) {
        self.cacheMB = cacheMB
        self.contextTokens = contextTokens
        self.fast = fast
    }

    /// Identificador estable. El 1 es modo rápido; el 0 es modo normal.
    public var id: String { "\(cacheMB):\(contextTokens):\(fast ? 1 : 0)" }

    public var modeName: String { fast ? "rápido" : "normal" }

    /// `2560:4096` vale para los dos modos. `2560:4096:1` solo para el modo rápido.
    public func matches(skipToken raw: String) -> Bool {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if token == id { return true }
        let parts = token.split(separator: ":").map(String.init)
        guard parts.count == 2 || parts.count == 3,
              Int(parts[0]) == cacheMB,
              Int(parts[1]) == contextTokens else { return false }
        if parts.count == 2 { return true }
        if parts[2] == "1" { return fast }
        if parts[2] == "0" { return !fast }
        return false
    }
}

/// Resultado de una combinación que terminó, para elegir la caché de la ventana larga.
public struct BenchScore: Equatable, Sendable {
    public var cacheMB: Int
    public var decodeTokS: Double
    public var peakBytes: UInt64

    public init(cacheMB: Int, decodeTokS: Double, peakBytes: UInt64) {
        self.cacheMB = cacheMB
        self.decodeTokS = decodeTokS
        self.peakBytes = peakBytes
    }
}

/// Plan de la medición. Sin `-tfBenchmark` queda apagado y la app no cambia.
public struct BenchmarkPlan: Equatable, Sendable {
    public var enabled: Bool
    public var combos: [BenchCombo]
    public var tokens: Int
    public var followUpContexts: [Int]
    public var skip: [String]
    public var sha: String
    public var pin: String
    /// Identifica esta campaña en el JSONL. Una línea de otra campaña no cuenta.
    public var runID: String
    /// Si es verdad, el JSONL anterior se vacía antes de escribir.
    public var reset: Bool

    public static let defaultCaches = [2560, 3584, 4096, 4608, 5120]
    public static let defaultContext = 4096
    public static let defaultFollowUp = [8192, 16384]
    public static let defaultTokens = 200

    public init(
        enabled: Bool,
        combos: [BenchCombo],
        tokens: Int,
        followUpContexts: [Int],
        skip: [String],
        sha: String,
        pin: String,
        runID: String,
        reset: Bool
    ) {
        self.enabled = enabled
        self.combos = combos
        self.tokens = tokens
        self.followUpContexts = followUpContexts
        self.skip = skip
        self.sha = sha
        self.pin = pin
        self.runID = runID
        self.reset = reset
    }

    /// `arguments` es `ProcessInfo.arguments`. `argumentDomain` es el dominio de
    /// argumentos de UserDefaults, por si el valor llega solo por ahí.
    public static func parse(arguments: [String], argumentDomain: [String: Any] = [:]) -> BenchmarkPlan {
        let map = merged(arguments: arguments, argumentDomain: argumentDomain)
        let off = BenchmarkPlan(
            enabled: false, combos: [], tokens: defaultTokens, followUpContexts: [],
            skip: [], sha: "", pin: "", runID: "", reset: false
        )
        guard truthy(map["tfBenchmark"]) else { return off }

        let cachesGiven = nonempty(map["tfBenchCaches"])
        let contextsGiven = nonempty(map["tfBenchContexts"])
        let caches = cachesGiven.map(ints) ?? defaultCaches
        let contexts = contextsGiven.map(ints) ?? [defaultContext]
        let fast = fastValue(map["tfBenchFast"])
        let tokens = positiveInt(map["tfBenchTokens"]) ?? defaultTokens
        let follow = (cachesGiven == nil && contextsGiven == nil) ? defaultFollowUp : []
        let skip = (map["tfBenchSkip"] ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let combos = caches.flatMap { cache in
            contexts.map { BenchCombo(cacheMB: cache, contextTokens: $0, fast: fast) }
        }
        return BenchmarkPlan(
            enabled: true,
            combos: combos,
            tokens: tokens,
            followUpContexts: follow,
            skip: skip,
            sha: (map["tfBenchSHA"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            pin: (map["tfBenchPin"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            runID: (map["tfBenchRun"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
            reset: truthy(map["tfBenchReset"])
        )
    }

    public func skips(_ combo: BenchCombo) -> Bool {
        skip.contains { combo.matches(skipToken: $0) }
    }

    /// La más rápida. A igualdad de tok/s, la de menor pico; si siguen iguales, la más pequeña.
    public static func bestCache(_ scores: [BenchScore]) -> Int? {
        guard var best = scores.first else { return nil }
        for score in scores.dropFirst() {
            let faster = score.decodeTokS > best.decodeTokS
            let sameSpeedSmallerPeak = score.decodeTokS == best.decodeTokS && score.peakBytes < best.peakBytes
            let sameFootprintSmallerCache = score.decodeTokS == best.decodeTokS
                && score.peakBytes == best.peakBytes
                && score.cacheMB < best.cacheMB
            if faster || sameSpeedSmallerPeak || sameFootprintSmallerCache {
                best = score
            }
        }
        return best.cacheMB
    }

    public static func followUpCombos(cacheMB: Int, contexts: [Int], fast: Bool) -> [BenchCombo] {
        contexts.map { BenchCombo(cacheMB: cacheMB, contextTokens: $0, fast: fast) }
    }

    public static func settledComboIDs(jsonl: String, runID: String = "") -> Set<String> {
        var ids = Set<String>()
        for obj in objects(jsonl) where accepts(obj, runID: runID) {
            guard let status = string(obj["status"]), status == "ok" || status == "error",
                  let combo = string(obj["combo"]) else { continue }
            ids.insert(combo)
        }
        return ids
    }

    /// La última combinación con `start` y sin `ok` ni `error`: la que un jetsam dejó a medias.
    public static func unfinishedComboID(jsonl: String, runID: String = "") -> String? {
        var open: String?
        for obj in objects(jsonl) where accepts(obj, runID: runID) {
            let status = string(obj["status"])
            let combo = string(obj["combo"])
            if status == "start", let combo { open = combo }
            if let combo, (status == "ok" || status == "error"), combo == open { open = nil }
            if status == "done" { open = nil }
        }
        return open
    }

    /// Último `ok` de cada combinación pedida. Sirve para reanudar y elegir la caché.
    public static func scores(jsonl: String, comboIDs: Set<String>, runID: String = "") -> [BenchScore] {
        var byID: [String: BenchScore] = [:]
        for obj in objects(jsonl) where accepts(obj, runID: runID) {
            guard string(obj["status"]) == "ok",
                  let id = string(obj["combo"]),
                  comboIDs.contains(id),
                  let decode = doubleValue(obj["decodeTokS"]) else { continue }
            let cache = intValue(obj["cacheMB"]) ?? Int(id.split(separator: ":").first.map(String.init) ?? "") ?? 0
            let peak = uintValue(obj["peakBytes"]) ?? UInt64(intValue(obj["peakMB"]) ?? 0) * 1_048_576
            byID[id] = BenchScore(cacheMB: cache, decodeTokS: decode, peakBytes: peak)
        }
        return Array(byID.values)
    }

    private static func objects(_ jsonl: String) -> [[String: Any]] {
        jsonl.split(whereSeparator: \.isNewline).compactMap { line in
            guard let data = String(line).data(using: .utf8) else { return nil }
            return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        }
    }

    private static func accepts(_ obj: [String: Any], runID: String) -> Bool {
        guard !runID.isEmpty else { return true }
        return string(obj["run"]) == runID
    }

    private static func merged(arguments: [String], argumentDomain: [String: Any]) -> [String: String] {
        var map = flags(in: arguments)
        for (key, value) in argumentDomain where map[key] == nil {
            if let text = domainString(value) { map[key] = text }
        }
        return map
    }

    /// `-nombre valor`, o `-nombre` solo, que cuenta como YES.
    private static func flags(in arguments: [String]) -> [String: String] {
        var map: [String: String] = [:]
        var index = 1
        while index < arguments.count {
            let arg = arguments[index]
            if arg == "--" {
                index += 1
                continue
            }
            let isFlag = arg.hasPrefix("-") && arg != "-"
            guard isFlag else {
                index += 1
                continue
            }
            let key = arg.hasPrefix("--") ? String(arg.dropFirst(2)) : String(arg.dropFirst())
            let next = index + 1
            if next < arguments.count, !arguments[next].hasPrefix("-") {
                map[key] = arguments[next]
                index += 2
            } else {
                map[key] = "YES"
                index += 1
            }
        }
        return map
    }

    private static func domainString(_ value: Any) -> String? {
        switch value {
        case let text as String: return text
        case let flag as Bool: return flag ? "YES" : "NO"
        case let number as Int: return String(number)
        case let number as Double:
            if number.rounded() == number, number >= Double(Int.min), number <= Double(Int.max) {
                return String(Int(number))
            }
            return String(number)
        case let number as NSNumber: return number.stringValue
        default: return nil
        }
    }

    private static func nonempty(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func truthy(_ raw: String?) -> Bool {
        switch raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "1", "yes", "true", "y": return true
        default: return false
        }
    }

    private static func fastValue(_ raw: String?) -> Bool {
        switch raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "0", "no", "false", "n": return false
        default: return true
        }
    }

    private static func positiveInt(_ raw: String?) -> Int? {
        guard let raw, let number = Int(raw.trimmingCharacters(in: .whitespacesAndNewlines)), number > 0 else {
            return nil
        }
        return number
    }

    private static func ints(_ raw: String) -> [Int] {
        raw.split(separator: ",").compactMap { part in
            guard let number = Int(part.trimmingCharacters(in: .whitespacesAndNewlines)), number > 0 else { return nil }
            return number
        }
    }

    private static func string(_ value: Any?) -> String? { value as? String }

    private static func intValue(_ value: Any?) -> Int? {
        switch value {
        case let number as Int: return number
        case let number as NSNumber: return number.intValue
        default: return nil
        }
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        switch value {
        case let number as Double: return number
        case let number as Int: return Double(number)
        case let number as NSNumber: return number.doubleValue
        default: return nil
        }
    }

    private static func uintValue(_ value: Any?) -> UInt64? {
        switch value {
        case let number as UInt64: return number
        case let number as Int: return number >= 0 ? UInt64(number) : nil
        case let number as NSNumber:
            let long = number.int64Value
            return long >= 0 ? UInt64(long) : nil
        default: return nil
        }
    }
}
