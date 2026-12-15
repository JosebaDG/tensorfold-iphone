import Foundation

/// Busca carpetas de modelo en Documentos con el mismo criterio que ya usaba la app:
/// hay `config.json`, no es una descarga `.partial`, y `model_type`, `architectures` o el nombre contienen el token.
public enum ModelFolderScan {
    /// Clave de la carpeta Documentos cuando el modelo está suelto en la raíz, no dentro de una subcarpeta.
    public static let documentsKey = "."

    /// El mismo chequeo que `ModelDiscovery` hacía en privado: el token está en el config o en el nombre.
    public static func matches(url: URL, token: String) -> Bool {
        let name = url.lastPathComponent.lowercased()
        let configURL = url.appendingPathComponent("config.json")
        var modelType = ""
        if let data = try? Data(contentsOf: configURL),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            modelType = (obj["model_type"] as? String ?? "").lowercased()
            if let archs = obj["architectures"] as? [String] {
                modelType += " " + archs.joined(separator: " ").lowercased()
            }
        }
        let needle = token.lowercased()
        return modelType.contains(needle) || name.contains(needle)
    }

    /// La raíz de Documentos, si ella misma es un modelo, y cada subcarpeta que también lo es.
    /// El orden es el de siempre: primero la raíz, luego lo que devuelve el sistema de archivos.
    public static func scan(documents: URL, token: String) -> [URL] {
        var found: [URL] = []
        if hasConfig(documents), matches(url: documents, token: token) {
            found.append(documents)
        }
        let kids = (try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil)) ?? []
        for kid in kids where !kid.lastPathComponent.hasSuffix(".partial") && hasConfig(kid) && matches(url: kid, token: token) {
            found.append(kid)
        }
        return found
    }

    /// `-tfRemoveModelFolder nombre` pide borrar esa carpeta de prueba. Nil si no viene.
    public static func folderToRemove(arguments: [String]) -> String? {
        namedArgument("tfRemoveModelFolder", arguments: arguments)
    }

    /// `-tfModelFolder nombre` elige esa carpeta sin abrir el menú. Nil si el argumento no viene.
    public static func launchFolder(arguments: [String], argumentDomain: [String: Any] = [:]) -> String? {
        if let name = namedArgument("tfModelFolder", arguments: arguments) { return name }
        if let raw = argumentDomain["tfModelFolder"] as? String {
            let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return name }
        }
        return nil
    }

    private static func namedArgument(_ name: String, arguments: [String]) -> String? {
        let flag = "-\(name)"
        let inline = "-\(name)="
        var index = 0
        while index < arguments.count {
            let arg = arguments[index]
            if arg == flag {
                let next = index + 1 < arguments.count ? arguments[index + 1] : ""
                let value = next.trimmingCharacters(in: .whitespacesAndNewlines)
                return value.isEmpty || value.hasPrefix("-") ? nil : value
            }
            if arg.hasPrefix(inline) {
                let value = String(arg.dropFirst(inline.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                return value.isEmpty ? nil : value
            }
            index += 1
        }
        return nil
    }

    /// La carpeta guardada si sigue en la lista. Si no hay elección, o ya no está, la primera: con una sola, es la de siempre.
    public static func choose(from found: [URL], savedKey: String?, documents: URL) -> URL? {
        guard !found.isEmpty else { return nil }
        if let savedKey, let hit = found.first(where: { key(of: $0, documents: documents) == savedKey }) {
            return hit
        }
        return found.first
    }

    public static func key(of url: URL, documents: URL) -> String {
        canonicalPath(url) == canonicalPath(documents) ? documentsKey : url.lastPathComponent
    }

    public static func label(of url: URL, documents: URL) -> String {
        canonicalPath(url) == canonicalPath(documents) ? "Documents" : url.lastPathComponent
    }

    private static func hasConfig(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.appendingPathComponent("config.json").path)
    }

    private static func canonicalPath(_ url: URL) -> String {
        var path = url.resolvingSymlinksInPath().path
        if path.count > 1, path.hasSuffix("/") { path.removeLast() }
        return path
    }
}
