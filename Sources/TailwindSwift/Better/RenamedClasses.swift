/// Classes that still work, but have a new name in Tailwind 4.
enum RenamedClasses {
    private static let names = [
        "flex-shrink": "shrink", "flex-shrink-0": "shrink-0", "flex-grow": "grow", "flex-grow-0": "grow-0",
        "break-words": "wrap-break-word", "overflow-ellipsis": "text-ellipsis", "order-none": "order-0",
        "decoration-slice": "box-decoration-slice", "decoration-clone": "box-decoration-clone",
        "bg-left-top": "bg-top-left", "bg-left-bottom": "bg-bottom-left", "bg-right-top": "bg-top-right", "bg-right-bottom": "bg-bottom-right",
        "object-left-top": "object-top-left", "object-left-bottom": "object-bottom-left",
        "object-right-top": "object-top-right", "object-right-bottom": "object-bottom-right",
    ]
    private static let starts = [
        ("bg-gradient-to-", "bg-linear-to-"), ("start-", "inset-s-"), ("-start-", "-inset-s-"), ("end-", "inset-e-"), ("-end-", "-inset-e-"),
    ]

    static func name(for name: String) -> String? { names[name] ?? start(name) }

    /// Also for what comes before brackets.
    static func start(_ name: String) -> String? {
        starts.first { name.hasPrefix($0.0) }.map { $0.1 + name.dropFirst($0.0.count) }
    }
}
