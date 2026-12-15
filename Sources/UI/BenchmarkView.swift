import SwiftUI

/// Pantalla de la medición. Solo aparece si el proceso se lanzó con `-tfBenchmark`.
struct BenchmarkView: View {
    let plan: BenchmarkPlan
    @StateObject private var runner = BenchmarkRunner()

    var body: some View {
        ZStack {
            TFTheme.bg.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text("Medición")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(TFTheme.lavender)
                Text(runner.headline)
                    .font(.headline)
                    .foregroundStyle(TFTheme.textSoft)
                    .accessibilityIdentifier("benchmark-headline")
                Text(runner.detail)
                    .font(.subheadline)
                    .foregroundStyle(TFTheme.textMuted)
                    .accessibilityIdentifier("benchmark-detail")
                ScrollView {
                    Text(runner.lines.joined(separator: "\n"))
                        .font(.caption.monospaced())
                        .foregroundStyle(TFTheme.textSoft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("benchmark-lines")
                }
            }
            .padding(20)
        }
        .onAppear { runner.start(plan) }
    }
}
