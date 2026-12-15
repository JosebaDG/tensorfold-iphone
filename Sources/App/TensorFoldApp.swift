import SwiftUI

@main
struct TensorFoldApp: App {
    // Only for the background model download: the system hands finished transfers to the app delegate.
    @UIApplicationDelegateAdaptor(TensorFoldAppDelegate.self) private var appDelegate

    /// Sin `-tfBenchmark` esto queda apagado y se abre el chat de siempre.
    private let benchmark = BenchmarkPlan.parse(
        arguments: ProcessInfo.processInfo.arguments,
        argumentDomain: UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
    )

    var body: some Scene {
        WindowGroup {
            if benchmark.enabled {
                BenchmarkView(plan: benchmark)
            } else {
                ContentView()
            }
        }
    }
}
