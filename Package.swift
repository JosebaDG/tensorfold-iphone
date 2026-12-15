// swift-tools-version:5.9
// The part of the model download that needs no phone: manifest, resume arithmetic, sha256 check, the partial
// folder and the downloader itself. The app compiles the same files as part of its own target (project.yml takes
// everything under Sources), so `swift test` on a Mac exercises the code that ships.
// ContextWindow is the menu of window sizes. The app compiles that file too; this target tests the allowed values.
// BenchmarkPlan lee los argumentos de la medición. La app compila el mismo archivo.
// CacheDeExpertos elige la caché de expertos por defecto según la RAM. La app compila el mismo archivo.
// TelemetryLog serializa las líneas de Documents/telemetry. La app compila el mismo archivo.
import PackageDescription

let package = Package(
    name: "ModelDownloadCore",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [
        .library(name: "ModelDownloadCore", targets: ["ModelDownloadCore"]),
        .library(name: "VoiceCore", targets: ["VoiceCore"]),
        .executable(name: "tfdl", targets: ["tfdl"]),
    ],
    targets: [
        .target(name: "ContextWindow", path: "Sources/ContextWindow"),
        .target(name: "CacheDeExpertos", path: "Sources/CacheDeExpertos"),
        .target(name: "TelemetryLog", path: "Sources/Telemetry"),
        .target(name: "BenchmarkPlan", path: "Sources/Benchmark"),
        .target(name: "ModelDownloadCore", path: "Sources/Models/Core"),
        .target(name: "VoiceCore", path: "Sources/Voice/Core"),
        .executableTarget(name: "tfdl", dependencies: ["ModelDownloadCore"], path: "Tools/tfdl"),
        .testTarget(name: "ModelDownloadCoreTests", dependencies: ["ModelDownloadCore", "tfdl"], path: "Tests/ModelDownloadCoreTests"),
        .testTarget(name: "VoiceCoreTests", dependencies: ["VoiceCore"], path: "Tests/VoiceCoreTests"),
        .testTarget(name: "ContextWindowTests", dependencies: ["ContextWindow"], path: "Tests/ContextWindowTests"),
        .testTarget(name: "CacheDeExpertosTests", dependencies: ["CacheDeExpertos"], path: "Tests/CacheDeExpertosTests"),
        .testTarget(name: "TelemetryLogTests", dependencies: ["TelemetryLog"], path: "Tests/TelemetryLogTests"),
        .testTarget(name: "BenchmarkPlanTests", dependencies: ["BenchmarkPlan"], path: "Tests/BenchmarkPlanTests"),
    ],
    swiftLanguageVersions: [.v5]
)
