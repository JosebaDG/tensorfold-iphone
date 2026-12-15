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

    public static func menuTitle(mb: Int, size: String) -> String {
        mb == maximaVelocidadMB ? "\(size) · máxima velocidad" : size
    }
}
