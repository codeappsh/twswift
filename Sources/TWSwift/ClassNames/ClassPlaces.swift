/// Where class names can be written in code.
public enum ClassPlaces {
    /// Their strings are class names.
    public static let functions: Set = ["cn", "cx", "clsx", "cva", "tv", "tw", "twMerge", "twJoin", "classNames", "classnames"]
    /// What starts a list of class names in a stylesheet.
    public static let apply = "@apply"

    /// Also `containerClassName`, and `:class` and `class:list` of other frameworks.
    public static func isAttribute(_ name: String) -> Bool {
        let name = name.lowercased()
        return name.hasSuffix("class") || name.hasSuffix("classname") || name.hasSuffix("classnames") || name == "class:list"
    }

    /// True for `=`, and false when it is part of `==`, `!=`, `<=` or `=>`. Takes the UTF-16 characters around it.
    public static func isAssignment(before: UInt16, after: UInt16) -> Bool {
        switch (before, after) {
        case (.equals, _), (.exclamation, _), (.less, _), (.greater, _), (_, .equals), (_, .greater): false
        default: true
        }
    }
}
