import Foundation

extension Bundle {
    /// The lines of a text file in this package.
    func lines(of name: String) -> [Substring] {
        guard let url = url(forResource: name, withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n")
    }
}
