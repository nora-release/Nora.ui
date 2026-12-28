import Foundation
import Testing
import UniformTypeIdentifiers
@testable import NoraUI

@MainActor
struct UploadTests {
    /// A folder with a picture, a note, and a folder in it holding another picture.
    private func withFolder(_ body: (URL) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "upload-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder.appending(path: "inner"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        for name in ["a.png", "b.txt", "inner/c.jpg"] { try Data("x".utf8).write(to: folder.appending(path: name)) }
        try await body(folder)
    }

    private func intake(
        accept: [UTType] = [], multiple: Bool = true, directory: Bool = false, maxCount: Int? = nil,
        beforeUpload: (@MainActor (URL, [URL]) async throws -> Bool)? = nil,
        onChange: ((UploadChange) -> Void)? = nil, onFiles: @escaping ([String]) -> Void
    ) -> UploadIntake {
        UploadIntake(
            accept: accept, multiple: multiple, directory: directory, maxCount: maxCount, beforeUpload: beforeUpload,
            onFiles: { onFiles($0.map(\.lastPathComponent)) }, onChange: onChange
        )
    }

    @Test func keepsAcceptedTypesAndLeavesFoldersOut() async throws {
        try await withFolder { folder in
            let given = ["a.png", "b.txt", "inner"].map { folder.appending(path: $0) } + [URL(string: "https://example.com/d.png")!]
            var all: [String] = [], images: [String] = []
            await intake { all = $0 }.accepted(from: given)
            await intake(accept: [.image]) { images = $0 }.accepted(from: given)
            #expect(all == ["a.png", "b.txt"])
            #expect(images == ["a.png"])
        }
    }

    @Test func readsFoldersThroughWhenAskedFor() async throws {
        try await withFolder { folder in
            var images: [String] = []
            await intake(accept: [.image], multiple: false, directory: true) { images = $0 }.accepted(from: [folder])
            #expect(images == ["a.png", "c.jpg"])
        }
    }

    @Test func beforeUploadRunsBeforeTheCountIsKept() async throws {
        struct Refused: Error {}
        let given = ["1.txt", "2.txt", "3.txt", "4.txt"].map { URL(filePath: "/nowhere/\($0)") }
        var files: [String] = [], changes: [Int] = []
        await intake(
            maxCount: 1,
            beforeUpload: { file, list in
                #expect(list.count == 4)
                if file.lastPathComponent == "1.txt" { throw Refused() }
                return file.lastPathComponent != "2.txt"
            },
            onChange: { changes.append($0.fileList.count) }
        ) { files = $0 }.accepted(from: given)
        #expect(files == ["3.txt"])
        #expect(changes == [1])
    }

    @Test func takesOneWithoutMultipleAndSaysNothingOfNone() async {
        let given = [URL(filePath: "/nowhere/1.txt"), URL(filePath: "/nowhere/2.txt")]
        var calls: [[String]] = []
        await intake(multiple: false) { calls.append($0) }.accepted(from: given)
        await intake(accept: [.image]) { calls.append($0) }.accepted(from: given)
        #expect(calls == [["1.txt"]])
    }
}
