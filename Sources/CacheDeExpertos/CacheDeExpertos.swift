import Foundation

/// Caché de expertos por defecto según la RAM del iPhone.
/// El defecto medido en 12 GB es 3584 MB. Por debajo del umbral se deja el defecto del autor.
public enum CacheDeExpertos {
    /// Misma velocidad que 4096 MB y un 4 % menos que la máxima velocidad, con 1,5 GB menos de pico.
    public static let defecto12GB = 3584
    /// Un iPhone de 12 GB informa un poco menos de 12 GiB. 11 GiB queda por encima de un iPhone de 8 GB.
    public static let umbral12GB: UInt64 = 11 * 1024 * 1024 * 1024
    /// Sigue en el menú. No es el defecto.
    public static let maximaVelocidadMB = 5120

    /// `authorDefaultMB` es el defecto del autor (2560 MB en modo rápido, 1536 MB en modo normal).
    /// En 8 GB se devuelve tal cual. En ~12 GB, y solo sin elección guardada, el defecto medido es 3584 MB.
    public static func defaultExpertCacheMB(physicalMemory: UInt64, authorDefaultMB: Int) -> Int {
        physicalMemory >= umbral12GB ? defecto12GB : authorDefaultMB
    }

    /// La elección guardada se conserva. `storedMB` <= 0 es «sin elección».
    public static func resolved(storedMB: Int, physicalMemory: UInt64, authorDefaultMB: Int) -> Int {
        storedMB > 0 ? storedMB : defaultExpertCacheMB(physicalMemory: physicalMemory, authorDefaultMB: authorDefaultMB)
    }

    /// GB del menú: 1024 MB, el mismo número que un GiB. 3584 MB es 3.5 GB, no 3.6 ni 3.1.
    public static func formatMB(_ mb: Int) -> String {
        guard mb >= 1024 else { return "\(mb) MB" }
        return String(format: "%.1f GB", locale: Locale(identifier: "en_US_POSIX"), Double(mb) / 1024.0)
    }

    public static func menuTitle(mb: Int) -> String {
        let size = formatMB(mb)
        return mb == maximaVelocidadMB ? "\(size) · máxima velocidad" : size
    }

    /// En 8 GB la lista del autor no cambia. En ~12 GB se ofrecen también 4608 y 5120.
    public static func menuChoices(physicalMemory: UInt64, authorChoices: [Int]) -> [Int] {
        guard physicalMemory >= umbral12GB else { return authorChoices }
        let extras = [4608, maximaVelocidadMB].filter { !authorChoices.contains($0) }
        return (authorChoices + extras).sorted()
    }

    /// En 8 GB se resta `engineNeedMB`, como el autor. En ~12 GB el tope es la memoria libre del proceso:
    /// restar 2900 MB bajaba 3584 a 3200, y 3200/1024 se leía «3.1 GB», que no está en el menú.
    /// El resultado es una opción del menú, así que la etiqueta y el valor efectivo coinciden.
    public static func capped(
        want: Int,
        availableMB: Int,
        engineNeedMB: Int,
        physicalMemory: UInt64,
        choices: [Int]
    ) -> Int {
        guard availableMB > 0 else { return want }
        if physicalMemory >= umbral12GB {
            let budget = max(128, (availableMB / 64) * 64)
            let raw = min(want, budget)
            if choices.contains(raw) { return raw }
            return choices.filter { $0 <= raw }.max() ?? raw
        }
        let fits = max(128, (availableMB - engineNeedMB) / 64 * 64)
        return min(want, fits)
    }
}
