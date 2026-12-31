import Foundation

/// Finds the classes in a project that can be fixed, and fixes them with `--fix`.
///
/// Ends with 0 when there are none left, with 1 when some were found, and with 2 when it couldn't look.
@main
struct Command {
    static let usage = """
        usage: npx twswift [--fix] [<file or folder>...]

        Replaces custom values and old names of Tailwind classes with standard classes, such as w-[16px] with w-4.
        Only shows them. With --fix it changes the files. Looks in this folder, or in the ones you name.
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
            if fixes { try found.forEach { try $0.fix() } } else { found.forEach { $0.show() } }
            finish(found, fixed: fixes)
        } catch {
            fail((error as? Failure)?.message ?? error.localizedDescription)
        }
    }

    private static func finish(_ found: [FixableFile], fixed: Bool) {
        guard !found.isEmpty else { return print("No classes to fix.") }
        let classes = count(found.map(\.changes.count).reduce(0, +), "class", "classes")
        let files = count(found.count, "file", "files")
        if fixed { return print("Replaced \(classes) in \(files).") }
        print("Found \(classes) to fix in \(files). Add --fix to fix them.")
        exit(1)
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
