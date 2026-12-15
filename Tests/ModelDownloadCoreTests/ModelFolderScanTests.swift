import XCTest
@testable import ModelDownloadCore

/// Carpetas que el escaneo debe aceptar o dejar fuera. El criterio es el de la app: `config.json` y el token en el config o en el nombre.
final class ModelFolderScanTests: XCTestCase {
    func testScanKeepsValidModelFoldersOnly() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("scan-" + UUID().uuidString.prefix(8))
        let docs = root.appendingPathComponent("Documents")
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }

        // La raíz de Documentos, el camino de siempre cuando config.json está suelto arriba.
        try Data(#"{"model_type":"qwen2"}"#.utf8).write(to: docs.appendingPathComponent("config.json"))
        try writeConfig(docs.appendingPathComponent("Qwen4-35B-A3B-NVFP4"),
                        #"{"model_type":"qwen3_5_moe","architectures":["Qwen3_5MoeForCausalLM"]}"#)
        // Vale por el nombre aunque el config no diga el token: así lo hacía el chequeo anterior.
        try writeConfig(docs.appendingPathComponent("MyQwen"), "{}")
        // Vale por architectures aunque el nombre no lleve el token.
        try writeConfig(docs.appendingPathComponent("copied-weights"), #"{"architectures":["Qwen2ForCausalLM"]}"#)

        try writeConfig(docs.appendingPathComponent("Llama-3"), #"{"model_type":"llama","architectures":["LlamaForCausalLM"]}"#)
        try writeConfig(docs.appendingPathComponent("notes"), "not-json")
        try writeConfig(docs.appendingPathComponent("Qwen4-old.partial"), #"{"model_type":"qwen2"}"#)
        try FileManager.default.createDirectory(at: docs.appendingPathComponent("QwenNoConfig"), withIntermediateDirectories: true)
        try Data("x".utf8).write(to: docs.appendingPathComponent("QwenNoConfig/readme.txt"))
        try Data("x".utf8).write(to: docs.appendingPathComponent("notes.txt"))

        let found = ModelFolderScan.scan(documents: docs, token: "qwen")
        XCTAssertEqual(Set(found.map(\.lastPathComponent)),
                       Set([docs.lastPathComponent, "Qwen4-35B-A3B-NVFP4", "MyQwen", "copied-weights"]))
        // Sin pesos, el orden es el nombre: copied-weights, Documents, MyQwen, Qwen4.
        XCTAssertEqual(found.map { ModelFolderScan.label(of: $0, documents: docs) },
                       ["copied-weights", "Documents", "MyQwen", "Qwen4-35B-A3B-NVFP4"])

        let empty = root.appendingPathComponent("empty")
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        XCTAssertTrue(ModelFolderScan.scan(documents: empty, token: "qwen").isEmpty)

        let picked = try XCTUnwrap(ModelFolderScan.choose(from: found, savedKey: "MyQwen", documents: docs))
        XCTAssertEqual(picked.lastPathComponent, "MyQwen")
        let unset = try XCTUnwrap(ModelFolderScan.choose(from: found, savedKey: nil, documents: docs))
        XCTAssertEqual(unset.lastPathComponent, "copied-weights")
        let missing = try XCTUnwrap(ModelFolderScan.choose(from: found, savedKey: "ya-no-esta", documents: docs))
        XCTAssertEqual(missing.lastPathComponent, "copied-weights")
        XCTAssertNil(ModelFolderScan.choose(from: [], savedKey: "MyQwen", documents: docs))
        XCTAssertEqual(ModelFolderScan.key(of: docs, documents: docs), ModelFolderScan.documentsKey)
        XCTAssertEqual(ModelFolderScan.label(of: docs, documents: docs), "Documents")
        let named = try XCTUnwrap(found.first { $0.lastPathComponent == "MyQwen" })
        XCTAssertEqual(ModelFolderScan.key(of: named, documents: docs), "MyQwen")
    }

    func testCompleteWeightsSortBeforeAConfigOnlyFolder() throws {
        let ranked = ModelFolderScan.ordered([
            ModelFolderScan.Candidate(key: "tf-probe", sortName: "tf-probe", complete: false),
            ModelFolderScan.Candidate(key: "Qwen4-35B-A3B-NVFP4", sortName: "Qwen4-35B-A3B-NVFP4", complete: true),
            ModelFolderScan.Candidate(key: "aaa-partial", sortName: "aaa-partial", complete: false),
            ModelFolderScan.Candidate(key: "Zebra", sortName: "Zebra", complete: true),
        ])
        XCTAssertEqual(ranked.map(\.key), ["Qwen4-35B-A3B-NVFP4", "Zebra", "aaa-partial", "tf-probe"])

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("weights-" + UUID().uuidString.prefix(8))
        let docs = root.appendingPathComponent("Documents")
        try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        try writeConfig(docs.appendingPathComponent("tf-probe"), #"{"model_type":"qwen2"}"#)
        let real = docs.appendingPathComponent("Qwen4-35B-A3B-NVFP4")
        try writeConfig(real, #"{"model_type":"qwen2"}"#)
        try Data().write(to: real.appendingPathComponent("model-00001-of-00011.safetensors"))
        let found = ModelFolderScan.scan(documents: docs, token: "qwen")
        XCTAssertEqual(found.map(\.lastPathComponent), ["Qwen4-35B-A3B-NVFP4", "tf-probe"])
        XCTAssertTrue(ModelFolderScan.hasCompleteWeights(real))
        XCTAssertFalse(ModelFolderScan.hasCompleteWeights(docs.appendingPathComponent("tf-probe")))
    }

    func testLaunchFolderArgument() {
        XCTAssertNil(ModelFolderScan.launchFolder(arguments: ["TensorFold"]))
        XCTAssertEqual(
            ModelFolderScan.launchFolder(arguments: ["TensorFold", "-tfModelFolder", "tf-probe"]),
            "tf-probe"
        )
        XCTAssertEqual(
            ModelFolderScan.launchFolder(arguments: ["TensorFold", "-tfModelFolder=MyQwen"]),
            "MyQwen"
        )
        XCTAssertNil(ModelFolderScan.launchFolder(arguments: ["TensorFold", "-tfModelFolder"]))
        XCTAssertEqual(
            ModelFolderScan.folderToRemove(arguments: ["TensorFold", "-tfRemoveModelFolder", "tf-probe"]),
            "tf-probe"
        )
        XCTAssertNil(ModelFolderScan.folderToRemove(arguments: ["TensorFold"]))
        XCTAssertEqual(
            ModelFolderScan.launchFolder(arguments: ["TensorFold"], argumentDomain: ["tfModelFolder": "tf-probe"]),
            "tf-probe"
        )
    }

    private func writeConfig(_ dir: URL, _ json: String) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: dir.appendingPathComponent("config.json"))
    }
}
