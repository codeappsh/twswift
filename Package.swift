// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "tailwind-swift",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "TailwindSwift", targets: ["TailwindSwift"])],
    targets: [
        .target(name: "TailwindSwift", resources: [.copy("Rules/TailwindClasses.txt"), .copy("Rules/TailwindVariants.txt")]),
        .testTarget(name: "TailwindSwiftTests", dependencies: ["TailwindSwift"], resources: [.copy("Fixtures")]),
    ]
)
