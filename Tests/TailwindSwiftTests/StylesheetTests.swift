import Foundation
import Testing
@testable import TailwindSwift

struct StylesheetTests {
    /// A new folder with this stylesheet in it, which is removed at the end.
    private func withStylesheet(_ css: String, _ test: (URL) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "app.css")
        try Data(css.utf8).write(to: file)
        try test(file)
    }

    @Test func noticesPackagesThatAreInstalledLater() throws {
        try withStylesheet("@import \"tailwindcss\";") { file in
            let stylesheet = TailwindStylesheet(file)
            #expect(stylesheet.isCurrent)
            let package = file.deletingLastPathComponent().appending(path: "node_modules/tailwindcss")
            try FileManager.default.createDirectory(at: package, withIntermediateDirectories: true)
            try Data("@theme { --color-new: red; }".utf8).write(to: package.appending(path: "index.css"))
            #expect(!stylesheet.isCurrent)
            #expect(TailwindStylesheet(file).theme.keys(in: "color") == ["new"])
        }
    }

    @Test func readsPastEveryKindOfComment() throws {
        try withStylesheet("/*/ @theme { --color-a: red; } */ @theme { --color-b: red; /**/ }") { file in
            #expect(TailwindStylesheet(file).theme.keys(in: "color") == ["b"])
        }
    }
}
