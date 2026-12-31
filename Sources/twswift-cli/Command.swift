import Foundation

/// Finds the classes in a project that can be fixed, and fixes them with `--fix`.
///
/// Also shows classes that conflict, which it never changes.
/// Ends with 0 when there is nothing left to fix, with 1 when there is, and with 2 when it couldn't look.
@main
struct Command {
    static let usage = """
        usage: npx twswift [--fix] [<file or folder>...]

        Replaces custom values and old names of Tailwind classes with standard classes, such as w-[16px] with w-4.
        Only shows them. With --fix it changes the files. Looks in this folder, or in the ones you name.
        Also shows classes that conflict, such as p-2 next to p-4. Which one to keep is up to you.
        """

    static func main() async {
        var paths: [String] = []
        var fixes = false
        for word in CommandLine.arguments.dropFirst() {
            switch word {
            case "--fix": fixes = true
            case "-h", "--help":
                print(usage)
                return
            case _ where word.hasPrefix("-"): fail("unknown option \(word)\n\(usage)")
            default: paths.append(word)
            }
        }
        do {
            let files = try SourceFiles.find(paths.isEmpty ? ["."] : paths)
            let found = try await Search(files).run()
            if fixes { try found.forEach { try $0.fix() } }
            // What was fixed can be somewhere else in the file now, and can conflict with its neighbors.
            let left = fixes ? try await Search(files).run(warns: false) : found
            left.forEach { $0.show() }
            finish(found, left: left, fixed: fixes)
        } catch {
            fail((error as? Failure)?.message ?? error.localizedDescription)
        }
    }

    private static func finish(_ found: [CheckedFile], left: [CheckedFile], fixed: Bool) {
        let fixable = found.filter { !$0.changes.isEmpty }
        let conflicting = left.filter { !$0.conflicts.isEmpty }
        if fixable.isEmpty, conflicting.isEmpty { return print("No classes to fix.") }
        let classes = count(fixable.map(\.changes.count).reduce(0, +), "class", "classes")
        if !fixable.isEmpty {
            let files = count(fixable.count, "file", "files")
            print(fixed ? "Fixed \(classes) in \(files)." : "Found \(classes) to fix in \(files). Add --fix to fix them.")
        }
        if !conflicting.isEmpty {
            let conflicts = count(conflicting.map(\.conflicts.count).reduce(0, +), "conflict", "conflicts")
            print("Found \(conflicts) in \(count(conflicting.count, "file", "files")). Only one of the classes counts, so remove the others.")
        }
        if !fixable.isEmpty, !fixed { exit(1) }
    }

    private static func count(_ number: Int, _ one: String, _ many: String) -> String { "\(number) \(number == 1 ? one : many)" }

    static func warn(_ message: String) { FileHandle.standardError.write(Data("twswift: \(message)\n".utf8)) }

    private static func fail(_ message: String) -> Never {
        warn(message)
        exit(2)
    }
}

struct Failure: Error {
    let message: String
}
