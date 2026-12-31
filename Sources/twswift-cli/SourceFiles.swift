import Foundation
import TWSwift

/// The files of a project, without those that git ignores.
struct SourceFiles {
    /// What was asked for, each once.
    private(set) var files: [URL] = []
    /// The CSS files of the whole project that import Tailwind. They can be outside of a folder that was asked for.
    private(set) var stylesheets: [URL] = []

    static func find(_ paths: [String]) throws -> SourceFiles {
        var files: Set<URL> = []
        var roots: Set<URL> = []
        for path in paths {
            let url = URL(real: path)
            var isFolder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder) else { throw Failure(message: "there is no \(path)") }
            files.formUnion(isFolder.boolValue ? list(url).filter { ClassName.fileExtensions.contains($0.pathExtension.lowercased()) } : [url])
            roots.insert(root(of: isFolder.boolValue ? url : url.deletingLastPathComponent()))
        }
        let stylesheets = Set(roots.flatMap(list)).filter { $0.pathExtension == "css" && TailwindStylesheet.importsTailwind($0) }
        return SourceFiles(files: files.sorted { $0.path < $1.path }, stylesheets: stylesheets.sorted { $0.path < $1.path })
    }

    /// The git repository around a folder. Without one, the folder this was started in when that is around it, or else the folder itself.
    private static func root(of folder: URL) -> URL {
        if let path = git(["rev-parse", "--show-toplevel"], in: folder)?.split(separator: "\n").first { return URL(real: String(path)) }
        let current = URL(real: ".")
        return folder.path.hasPrefix(current.path + "/") ? current : folder
    }

    private static func list(_ folder: URL) -> [URL] {
        let paths = git(["ls-files", "-z", "--cached", "--others", "--exclude-standard"], in: folder)?.split(separator: "\0").map(String.init)
        return (paths.map { $0.map { folder.appendingPathComponent($0) } } ?? walk(folder)).filter(isFile)
    }

    /// For a folder that isn't in a git repository.
    private static func walk(_ folder: URL) -> [URL] {
        let ignored: Set = ["node_modules", "dist", "build", "out", "vendor"]
        guard let items = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return [] }
        return items.compactMap { item in
            guard let url = item as? URL else { return nil }
            if ignored.contains(url.lastPathComponent) { items.skipDescendants() }
            return url
        }
    }

    /// Not a link, so that no file comes twice. A deleted file can still be in git's list.
    private static func isFile(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true && !url.pathComponents.contains("node_modules")
    }

    private static func git(_ arguments: [String], in folder: URL) -> String? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["git", "-C", folder.path] + arguments
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return process.terminationStatus == 0 ? String(decoding: data, as: UTF8.self) : nil
    }
}
