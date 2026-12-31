import Foundation
import Testing
@testable import twswift_cli

@Suite struct CommandTests {
    @Test func fixesAProject() async throws {
        let folder = try Self.makeProject()
        defer { try? FileManager.default.removeItem(at: folder) }
        let files = try SourceFiles.find([folder.path])
        #expect(files.files.map(\.lastPathComponent) == ["app.css", "page.tsx"])

        let found = try await Search(files).run()
        #expect(found.map { $0.changes.map(\.name) } == [["w-[16px]"]])
        try found.forEach { try $0.fix() }
        #expect(try String(contentsOf: folder.appendingPathComponent("page.tsx"), encoding: .utf8) == "<p className=\"w-4 p-4\">w-[16px]</p>")
        #expect(try await Search(SourceFiles.find([folder.path])).run().isEmpty)
    }

    @Test func findsConflictsAndLeavesThem() async throws {
        let folder = try Self.makeProject()
        defer { try? FileManager.default.removeItem(at: folder) }
        let page = folder.appendingPathComponent("page.tsx")
        let text = "<p className=\"p-2 w-4 p-4\" />"
        try Data(text.utf8).write(to: page)
        let found = try await Search(SourceFiles.find([folder.path])).run()
        #expect(found.map { $0.conflicts.map { $0.map(\.name) } } == [[["p-2", "p-4"]]])
        try found.forEach { try $0.fix() }
        #expect(try String(contentsOf: page, encoding: .utf8) == text)
    }

    @Test func saysWhenTailwindIsNotInstalled() async throws {
        let folder = try Self.makeProject()
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.removeItem(at: folder.appendingPathComponent("node_modules"))
        await #expect(throws: Failure.self) { try await Search(SourceFiles.find([folder.path])).run() }
    }

    private static func makeProject() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let files = [
            "app.css": "@import \"tailwindcss\";",
            "page.tsx": "<p className=\"w-[16px] p-4\">w-[16px]</p>",
            "node_modules/tailwindcss/index.css": "@theme { --spacing: 0.25rem; }",
            "node_modules/tailwindcss/page.tsx": "<p className=\"w-[16px]\" />",
        ]
        for (path, text) in files {
            let url = folder.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url)
        }
        return folder
    }
}
