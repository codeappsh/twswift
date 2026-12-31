import Foundation

/// The variables of a project's CSS. Those from `@theme` also decide which classes there are.
struct TailwindTheme {
    /// In the order they were written.
    private var names: [String] = []
    private var themeValues: [String: String] = [:]
    /// From `:root`, which the theme often refers to.
    private var variables: [String: String] = [:]

    // MARK: Reading

    mutating func setVariable(_ name: String, to value: String, replacing: Bool = true) {
        if replacing || variables[name] == nil { variables[name] = value }
    }

    /// `initial` removes a value, or with a star all that start the same.
    mutating func set(_ name: String, to value: String) {
        guard value == "initial" else {
            if themeValues.updateValue(value, forKey: name) == nil { names.append(name) }
            return
        }
        let start = name.hasSuffix("*") ? String(name.dropLast()) : nil
        names.removeAll { $0 == name || (start != nil && $0.hasPrefix(start!)) }
        themeValues = themeValues.filter { $0.key != name && (start == nil || !$0.key.hasPrefix(start!)) }
    }

    // MARK: Values

    /// The names after `--color-`, `--radius-` and so on.
    func keys(in group: String) -> [String] {
        let start = "--\(group)-"
        let others = Self.otherGroups[group, default: []].map { start + $0 }
        return names.filter { name in
            name.hasPrefix(start) && !name.dropFirst(start.count).contains("--") && !others.contains { name.hasPrefix($0) }
        }.map { String($0.dropFirst(start.count)) }
    }

    /// These start like a group but are not part of it.
    private static let otherGroups = ["font": ["weight-"], "text": ["shadow-"], "inset": ["shadow-"]]

    func value(_ name: String) -> String? { themeValues[name] ?? variables[name] }

    // MARK: Filling in

    /// Fills in variables and does the arithmetic, so `calc(var(--spacing) * 4)` becomes `1rem`.
    func resolve(_ value: String) -> String {
        guard value.utf8.contains(UInt8(ascii: "(")) else { return value }
        return CSSFunction.replacingCalculations(in: fillIn(value, depth: 0)) { CSSNumber.calculate($0)?.text }
    }

    /// Fills in what `@theme` says. Other variables can change on the page.
    func filled(_ value: String) -> String { fillIn(value, depth: 0, from: themeValues) }

    func color(_ value: String) -> CSSColor? { CSSColor(fillIn(value, depth: 0)) }

    func isColor(_ value: String) -> Bool { ["currentcolor", "inherit"].contains(value.lowercased()) || color(value) != nil }

    /// Variables can refer to themselves, so this stops at some depth.
    private func fillIn(_ value: String, depth: Int, from values: [String: String]? = nil) -> String {
        guard depth < 20, let function = CSSFunction.first(["var"], in: value) else { return value }
        let name = function.arguments[0]
        // A fallback can have commas of its own.
        let fallback = function.arguments.dropFirst().joined(separator: ", ")
        let after = fillIn(String(value[function.range.upperBound...]), depth: depth, from: values)
        let known = values.map { $0[name] } ?? self.value(name)
        guard let replacement = known ?? (fallback.isEmpty || values != nil ? nil : fallback) else {
            return value[..<function.range.upperBound] + after
        }
        return value[..<function.range.lowerBound] + fillIn(replacement, depth: depth + 1, from: values) + after
    }
}
