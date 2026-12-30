// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "twswift",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "TWSwift", targets: ["TWSwift"])],
    targets: [
        .target(name: "TWSwift", resources: [.copy("Rules/TailwindClasses.txt"), .copy("Rules/TailwindVariants.txt")]),
        .testTarget(name: "TWSwiftTests", dependencies: ["TWSwift"], resources: [.copy("Fixtures")]),
    ]
)
