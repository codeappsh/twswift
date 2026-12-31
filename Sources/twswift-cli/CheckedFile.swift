import Foundation
import TWSwift

/// A file with classes that can be fixed, or that conflict.
struct CheckedFile: Sendable {
    let url: URL
    let changes: [ClassName]
    /// Classes that set the same CSS, together.
    let conflicts: [[ClassName]]
    private let text: String
    private let betterNames: [String: String]

    /// Nil when every class is fine.
    init?(url: URL, text: String, classes: [ClassName], betterNames: [String: String], conflicts: [[ClassName]]) {
        changes = classes.filter { betterNames[$0.name] != nil }
        guard !changes.isEmpty || !conflicts.isEmpty else { return nil }
        self.url = url
        self.text = text
        self.betterNames = betterNames
        self.conflicts = conflicts
    }

    func fix() throws {
        guard !changes.isEmpty else { return }
        try Data(ClassName.replace(changes, in: text, with: betterNames).utf8).write(to: url, options: .atomic)
    }

    func show() {
        print(url.relativePath(to: "."))
        let fixes = changes.map { (place: $0.range.lowerBound, text: "\($0.name) → \(betterNames[$0.name] ?? "")") }
        let warnings = conflicts.map { (place: $0[0].range.lowerBound, text: Self.warning($0.map(\.name))) }
        let characters = Array(text.utf16)
        var line = 1, lineStart = 0, position = 0
        for (place, text) in (fixes + warnings).sorted(by: { $0.place < $1.place }) {
            while position < place {
                position += 1
                if characters[position - 1] == 10 { (line, lineStart) = (line + 1, position) }
            }
            print("  \(line):\(position - lineStart + 1)  \(text)")
        }
        print()
    }

    private static func warning(_ names: [String]) -> String {
        if Set(names).count == 1 { return "\(names[0]) is there \(names.count == 2 ? "twice" : "\(names.count) times")" }
        return "\(names.dropLast().joined(separator: ", ")) and \(names.last!) conflict"
    }
}

extension URL {
    /// A path without links in it. Foundation's own way leaves out the `/private` that other tools give.
    init(real path: String) {
        let found = realpath(path, nil)
        defer { free(found) }
        self.init(fileURLWithPath: found.map { String(cString: $0) } ?? path)
    }

    /// The path from a folder, when this is in it.
    func relativePath(to folder: String) -> String {
        let folder = URL(real: folder).path + "/"
        return path.hasPrefix(folder) ? String(path.dropFirst(folder.count)) : path
    }
}
