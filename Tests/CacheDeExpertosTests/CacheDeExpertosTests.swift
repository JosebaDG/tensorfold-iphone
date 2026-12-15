import XCTest
@testable import CacheDeExpertos

/// Defecto del autor, leído del código y sin cambiarlo en 8 GB:
/// 2560 MB en modo rápido (`FastMode.cacheMB`), 1536 MB en modo normal.
final class CacheDeExpertosTests: XCTestCase {
    private let authorFastMB = 2560
    private let authorNormalMB = 1536
    private let eightGB: UInt64 = 8 * 1024 * 1024 * 1024
    /// Un poco menos de 12 GiB, como informa un iPhone de 12 GB.
    private var reported12GB: UInt64 { 12 * 1024 * 1024 * 1024 - 256 * 1024 * 1024 }

    func testEightGBKeepsTheAuthorDefault() {
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: eightGB, authorDefaultMB: authorFastMB),
            authorFastMB
        )
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: eightGB, authorDefaultMB: authorNormalMB),
            authorNormalMB
        )
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: CacheDeExpertos.umbral12GB - 1, authorDefaultMB: authorFastMB),
            authorFastMB
        )
    }

    func testTwelveGBUses3584WhenNothingIsSaved() {
        XCTAssertGreaterThanOrEqual(reported12GB, CacheDeExpertos.umbral12GB)
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: reported12GB, authorDefaultMB: authorFastMB),
            CacheDeExpertos.defecto12GB
        )
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: reported12GB, authorDefaultMB: authorNormalMB),
            CacheDeExpertos.defecto12GB
        )
        XCTAssertEqual(
            CacheDeExpertos.defaultExpertCacheMB(physicalMemory: CacheDeExpertos.umbral12GB, authorDefaultMB: authorFastMB),
            3584
        )
        XCTAssertEqual(
            CacheDeExpertos.resolved(storedMB: 0, physicalMemory: reported12GB, authorDefaultMB: authorFastMB),
            3584
        )
    }

    func testSavedChoiceIsKept() {
        XCTAssertEqual(
            CacheDeExpertos.resolved(storedMB: 5120, physicalMemory: reported12GB, authorDefaultMB: authorFastMB),
            5120
        )
        XCTAssertEqual(
            CacheDeExpertos.resolved(storedMB: authorFastMB, physicalMemory: reported12GB, authorDefaultMB: authorFastMB),
            authorFastMB
        )
        XCTAssertEqual(
            CacheDeExpertos.resolved(storedMB: authorNormalMB, physicalMemory: eightGB, authorDefaultMB: authorNormalMB),
            authorNormalMB
        )
    }

    func testMaximaVelocidadStaysLabeledInTheMenu() {
        XCTAssertEqual(CacheDeExpertos.maximaVelocidadMB, 5120)
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 5120, size: "5.0 GB"), "5.0 GB · máxima velocidad")
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 3584, size: "3.5 GB"), "3.5 GB")
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 4096, size: "4.0 GB"), "4.0 GB")
    }
}
