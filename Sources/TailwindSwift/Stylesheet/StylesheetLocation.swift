import Foundation

/// Finds the file an `@import` means, also in installed packages.
enum StylesheetLocation {
    static func find(_ path: String, from file: URL) -> URL? {
        let folder = file.deletingLastPathComponent()
        let nearby = folder.appending(path: path)
        if path.hasPrefix(".") || path.hasPrefix("/") { return nearby }
        if path.hasSuffix(".css"), FileManager.default.isReadableFile(atPath: nearby.path) { return nearby }
        return findPackage(path, from: folder)
    }

    /// Looks in `node_modules` of this folder and of those around it.
    private static func findPackage(_ path: String, from folder: URL) -> URL? {
        let parts = path.split(separator: "/").map(String.init)
        let nameLength = path.hasPrefix("@") ? 2 : 1
        guard parts.count >= nameLength else { return nil }
        let name = parts.prefix(nameLength).joined(separator: "/")
        let rest = parts.dropFirst(nameLength).joined(separator: "/")
        var folder = folder
        while folder.path != "/" {
            let package = folder.appending(path: "node_modules/\(name)")
            if FileManager.default.fileExists(atPath: package.path) { return stylesheet(rest, in: package) }
            folder = folder.deletingLastPathComponent()
        }
        return nil
    }

    private static func stylesheet(_ path: String, in package: URL) -> URL {
        let data = try? Data(contentsOf: package.appending(path: "package.json"))
        let settings = data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        let exports = settings?["exports"] as? [String: Any]
        let exported = target(exports?[path.isEmpty ? "." : "./" + path])
        let main = path.isEmpty ? settings?["style"] as? String ?? "index.css" : path
        return package.appending(path: exported ?? main)
    }

    /// An export is a path, or paths for different uses.
    private static func target(_ export: Any?) -> String? {
        if let path = export as? String { return path.hasSuffix(".css") ? path : nil }
        guard let uses = export as? [String: Any] else { return nil }
        return target(uses["style"]) ?? target(uses["default"])
    }
}
