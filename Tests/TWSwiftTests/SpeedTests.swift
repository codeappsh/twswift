import Foundation
import Testing
@testable import TWSwift

/// What `scripts/speed.mjs` starts to compare the speed with Tailwind.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["SPEED_CLASSES"] != nil))
struct SpeedTests {
    /// The classes of all files that use one CSS file.
    private struct UsedClasses: Codable {
        let css: String
        let names: [String]
    }

    private let classes = URL(filePath: ProcessInfo.processInfo.environment["SPEED_CLASSES"] ?? "")

    /// Reads the classes of every project once, so that both sides fix the same ones.
    @Test func gather() throws {
        let projects = try JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: classes))
        try JSONEncoder().encode(projects.mapValues(usedClasses)).write(to: classes)
    }

    /// One round.
    @Test func speed() throws {
        let projects = try JSONDecoder().decode([String: [UsedClasses]].self, from: Data(contentsOf: classes))
        measure("Suggest classes") { Tailwind(TailwindStylesheet(Fixtures.folder.appending(path: "project/app.css"))).classes }
        for (project, used) in projects.sorted(by: { $0.key < $1.key }) {
            measure("Fix classes in \(project)") {
                used.map { used in
                    let betterNames = BetterNames(Tailwind(TailwindStylesheet(URL(filePath: used.css))))
                    return used.names.map(betterNames.name)
                }
            }
        }
    }

    private func usedClasses(in paths: [String]) -> [UsedClasses] {
        let files = paths.map { URL(filePath: $0) }
        let stylesheets = files.filter { $0.pathExtension == "css" && TailwindStylesheet.importsTailwind($0) }
        var names: [URL: Set<String>] = [:]
        for file in files where ClassName.fileExtensions.contains(file.pathExtension) {
            guard let text = try? String(contentsOf: file, encoding: .utf8),
                  let stylesheet = TailwindStylesheet.nearest(to: file, among: stylesheets) else { continue }
            names[stylesheet, default: []].formUnion(ClassName.all(in: text, fileExtension: file.pathExtension).map(\.name))
        }
        return names.filter { !$0.value.isEmpty && TailwindStylesheet($0.key).missingImports.isEmpty }
            .map { UsedClasses(css: $0.key.path, names: $0.value.sorted()) }
            .sorted { $0.css < $1.css }
    }

    private func measure<Result>(_ job: String, _ work: () -> Result) {
        var result: Result?
        let time = ContinuousClock().measure { result = work() }
        withExtendedLifetime(result) { print("speed \(time / .milliseconds(1)) \(job)") }
    }
}
