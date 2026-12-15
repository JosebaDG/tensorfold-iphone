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
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 5120), "5.0 GB · máxima velocidad")
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 3584), "3.5 GB")
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 4096), "4.0 GB")
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: 4608), "4.5 GB")
    }

    /// Lista del modo normal, la que el iPhone mostraba hasta 4.0 GB.
    private let authorNormalChoices = [1024, 1536, 2048, 2560, 3072, 3584, 4096]

    func testEightGBKeepsTheAuthorMenu() {
        XCTAssertEqual(
            CacheDeExpertos.menuChoices(physicalMemory: eightGB, authorChoices: authorNormalChoices),
            authorNormalChoices
        )
    }

    func testTwelveGBMenuOffers5120() {
        let menu = CacheDeExpertos.menuChoices(physicalMemory: reported12GB, authorChoices: authorNormalChoices)
        XCTAssertEqual(menu, [1024, 1536, 2048, 2560, 3072, 3584, 4096, 4608, 5120])
        XCTAssertEqual(menu.map(CacheDeExpertos.menuTitle(mb:)), [
            "1.0 GB", "1.5 GB", "2.0 GB", "2.5 GB", "3.0 GB", "3.5 GB", "4.0 GB", "4.5 GB",
            "5.0 GB · máxima velocidad",
        ])
    }

    func test3584ReadsAsThreePointFiveGB() {
        XCTAssertEqual(CacheDeExpertos.formatMB(3584), "3.5 GB")
        XCTAssertEqual(CacheDeExpertos.formatMB(4096), "4.0 GB")
        XCTAssertEqual(CacheDeExpertos.formatMB(5120), "5.0 GB")
        XCTAssertNotEqual(CacheDeExpertos.formatMB(3200), "3.5 GB")
    }

    /// Los 6140 MB libres y el engineNeed de 2900 del modo normal son los que dejaron 3200 MB («3.1 GB»).
    func testTwelveGBKeeps3584InsteadOfThe3200Cap() {
        let choices = CacheDeExpertos.menuChoices(physicalMemory: reported12GB, authorChoices: authorNormalChoices)
        let onTwelve = CacheDeExpertos.capped(
            want: 3584, availableMB: 6140, engineNeedMB: 2900,
            physicalMemory: reported12GB, choices: choices
        )
        XCTAssertEqual(onTwelve, 3584)
        XCTAssertEqual(CacheDeExpertos.menuTitle(mb: onTwelve), "3.5 GB")
        XCTAssertTrue(choices.contains(onTwelve))

        let onEight = CacheDeExpertos.capped(
            want: 3584, availableMB: 6140, engineNeedMB: 2900,
            physicalMemory: eightGB, choices: authorNormalChoices
        )
        XCTAssertEqual(onEight, 3200)
    }
}
