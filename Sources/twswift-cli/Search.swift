import Foundation
import TWSwift

/// Looks for better names in files, on all cores.
struct Search {
    private let files: SourceFiles

    init(_ files: SourceFiles) { self.files = files }

    private struct ReadFile: Sendable {
        let url: URL
        let text: String
        let classes: [ClassName]
    }

    func run() async throws -> [FixableFile] {
        guard !files.stylesheets.isEmpty else {
            throw Failure(message: "no CSS file here has @import \"tailwindcss\" in it. This needs a project with Tailwind CSS 4.")
        }
        let read = await Self.inParallel(files.files) { Self.read($0) }
        var found: [FixableFile] = []
        var skipped: [URL] = []
        var searched = 0
        for (stylesheet, files) in Dictionary(grouping: read, by: { TailwindStylesheet.nearest(to: $0.url, among: self.files.stylesheets) }) {
            guard let stylesheet else { continue }
            guard let names = await Self.betterNames(for: Set(files.flatMap { $0.classes.map(\.name) }), stylesheet) else {
                skipped.append(stylesheet)
                continue
            }
            searched += files.count
            found += files.compactMap { FixableFile(url: $0.url, text: $0.text, classes: $0.classes, betterNames: names) }
        }
        let missing = skipped.count == 1 ? skipped[0].relativePath(to: ".") : "\(skipped.count) CSS files"
        if !skipped.isEmpty, searched == 0 {
            throw Failure(message: "Tailwind isn't installed for \(missing). Install the project's packages first.")
        }
        if !skipped.isEmpty { Command.warn("skipped the files that use \(missing), because Tailwind isn't installed there") }
        return found.sorted { $0.url.path < $1.url.path }
    }

    /// Nil for files that aren't text or have no classes.
    private static func read(_ url: URL) -> ReadFile? {
        // Decoded here, because Foundation leaves out the mark that some files start with.
        guard let data = try? Data(contentsOf: url) else { return nil }
        let text = String(decoding: data, as: UTF8.self)
        guard text.utf8.elementsEqual(data) else { return nil }
        let classes = ClassName.all(in: text, fileExtension: url.pathExtension)
        return classes.isEmpty ? nil : ReadFile(url: url, text: text, classes: classes)
    }

    /// Nil when Tailwind isn't installed, because its sizes and colors are unknown then.
    private static func betterNames(for names: Set<String>, _ url: URL) async -> [String: String]? {
        let stylesheet = TailwindStylesheet(url)
        guard !stylesheet.missingImports.contains(where: { $0.hasPrefix("tailwindcss") }) else { return nil }
        let betterNames = BetterNames(Tailwind(stylesheet))
        let found = await inParallel(Array(names)) { name in betterNames.name(for: name).map { (name, $0) } }
        return Dictionary(uniqueKeysWithValues: found)
    }

    /// In as many parts as there are cores.
    private static func inParallel<Item: Sendable, Result: Sendable>(
        _ items: [Item], _ work: @escaping @Sendable (Item) -> Result?
    ) async -> [Result] {
        let parts = ProcessInfo.processInfo.activeProcessorCount
        return await withTaskGroup(of: [Result].self) { group in
            for part in 0..<parts {
                group.addTask { stride(from: part, to: items.count, by: parts).compactMap { work(items[$0]) } }
            }
            return await group.reduce(into: []) { $0 += $1 }
        }
    }
}
