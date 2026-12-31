import Foundation

/// Finds the stylesheet that a file of a project belongs to.
extension TailwindStylesheet {
    /// True for a CSS file with `@import "tailwindcss"` in it, or with a part of Tailwind such as `tailwindcss/theme`.
    public static func importsTailwind(_ file: URL) -> Bool {
        guard let text = try? Data(contentsOf: file) else { return false }
        return ["\"", "'"].contains { text.range(of: Data("@import \($0)tailwindcss".utf8)) != nil }
    }

    /// The one that shares the most folders with the file. Of two that are as close, the one with the shorter path.
    public static func nearest(to file: URL, among stylesheets: [URL]) -> URL? {
        let folders = file.pathComponents
        func closeness(_ url: URL) -> Int {
            zip(url.pathComponents, folders).prefix { $0 == $1 }.count * 100 - url.pathComponents.count
        }
        return stylesheets.max { closeness($0) < closeness($1) }
    }
}
