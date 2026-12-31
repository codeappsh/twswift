/// A class name in a source file.
public struct ClassName: Hashable, Sendable {
    public let name: String
    /// Where it is, counted in UTF-16 as in `NSRange`.
    public let range: Range<Int>

    /// The kinds of files that can have class names in them. Others are read as code with strings.
    public static let fileExtensions: Set<String> = Set(SourceLanguage.known.keys)

    /// Finds the class names in attributes, in functions such as `cn(…)` and after `@apply`.
    /// The file extension tells how to read the text.
    public static func all(in text: String, fileExtension: String) -> [ClassName] {
        var reader = ClassNameReader()
        return reader.read(Array(text.utf16), in: SourceLanguage(fileExtension: fileExtension))
    }

    /// The text with other names in the place of these.
    public static func replace(_ names: [ClassName], in text: String, with newNames: [String: String]) -> String {
        let old = Array(text.utf16)
        var new: [UInt16] = []
        var end = 0
        for name in names {
            guard let newName = newNames[name.name] else { continue }
            new += old[end..<name.range.lowerBound] + Array(newName.utf16)
            end = name.range.upperBound
        }
        return String(decoding: new + old[end...], as: UTF16.self)
    }
}
