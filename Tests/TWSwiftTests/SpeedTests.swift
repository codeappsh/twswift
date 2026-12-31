import Foundation
import Testing
@testable import TWSwift

/// One round of the jobs in `scripts/speed.mjs`, which starts this and compares it with Tailwind.
@Test(.enabled(if: ProcessInfo.processInfo.environment["MEASURE_SPEED"] != nil))
func speed() throws {
    let names = try String(contentsOf: Fixtures.folder.appending(path: "canonical.txt"), encoding: .utf8)
        .split(separator: "\n").map { String($0.prefix { $0 != " " }) }
    let tailwind = measure("list") { Tailwind(TailwindStylesheet(Fixtures.folder.appending(path: "project/app.css"))) }
    _ = measure("css") { tailwind.classes.map { tailwind.css(of: $0, color: tailwind.color(of: $0)) } }
    _ = measure("names") {
        let betterNames = BetterNames(tailwind)
        return names.map(betterNames.name)
    }
}

private func measure<Result>(_ job: String, _ work: () -> Result) -> Result {
    var result: Result?
    let time = ContinuousClock().measure { result = work() }
    print("speed \(job) \(time / .milliseconds(1))")
    return result!
}
