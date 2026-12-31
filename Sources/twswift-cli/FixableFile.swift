import Foundation
import TWSwift

/// A file with classes that have a better name.
struct FixableFile {
    let url: URL
    let changes: [ClassName]
    private let text: String
    private let betterNames: [String: String]

    /// Nil when every class is fine.
    init?(url: URL, text: String, classes: [ClassName], betterNames: [String: String]) {
        changes = classes.filter { betterNames[$0.name] != nil }
        guard !changes.isEmpty else { return nil }
        self.url = url
        self.text = text
        self.betterNames = betterNames
    }

    func fix() throws {
        try Data(ClassName.replace(changes, in: text, with: betterNames).utf8).write(to: url, options: .atomic)
    }

    func show() {
        print(url.relativePath(to: "."))
        let characters = Array(text.utf16)
        var line = 1, lineStart = 0, position = 0
        for change in changes {
            while position < change.range.lowerBound {
                position += 1
                if characters[position - 1] == 10 { (line, lineStart) = (line + 1, position) }
            }
            print("  \(line):\(position - lineStart + 1)  \(change.name) → \(betterNames[change.name] ?? "")")
        }
        print()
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
