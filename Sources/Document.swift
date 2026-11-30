import Foundation

struct ReaderError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct MarkdownFile {
    let url: URL
    let text: String
    let byteCount: Int

    init(_ url: URL) throws {
        let properties = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard properties.isRegularFile == true else { throw ReaderError("Choose a Markdown file.") }
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        self.url = url
        self.text = try Self.decode(data)
        self.byteCount = data.count
    }

    static func decode(_ data: Data) throws -> String {
        if data.starts(with: [0xff, 0xfe]) || data.starts(with: [0xfe, 0xff]),
           let text = String(data: data, encoding: .utf16) { return text }
        let bytes = data.starts(with: [0xef, 0xbb, 0xbf]) ? data.dropFirst(3) : data[...]
        guard let text = String(data: bytes, encoding: .utf8), !text.utf8.contains(0) else {
            throw ReaderError("Leafmark reads UTF-8 and UTF-16 Markdown. This file appears to use another encoding or contain binary data.")
        }
        return text
    }

    func unifiedDiff(against other: URL?) throws -> String {
        let baseline: String
        let label: String
        if let other {
            baseline = try MarkdownFile(other).text
            label = other.lastPathComponent
        } else {
            let parent = url.deletingLastPathComponent()
            let (code, data) = try Self.run("/usr/bin/git",
                ["--no-pager", "-C", parent.path, "cat-file", "blob", "HEAD:./" + url.lastPathComponent])
            guard code == 0 else {
                throw ReaderError("No Git HEAD version is available for this file. Choose a file to compare it with.")
            }
            baseline = try Self.decode(data)
            label = "HEAD / " + url.lastPathComponent
        }

        // Swift String equality treats different Unicode normalizations as equal.
        if baseline.utf8.elementsEqual(text.utf8) { return "" }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false,
                                                attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: folder) }
        let before = folder.appendingPathComponent("before"), after = folder.appendingPathComponent("after")
        try baseline.write(to: before, atomically: false, encoding: .utf8)
        try text.write(to: after, atomically: false, encoding: .utf8)
        let (code, data) = try Self.run("/usr/bin/diff", ["-au", "-L", label, "-L", url.lastPathComponent, before.path, after.path])
        guard code == 0 || code == 1 else { throw ReaderError("The system diff tool could not compare these files.") }
        return String(decoding: data, as: UTF8.self)
    }

    private static func run(_ executable: String, _ arguments: [String]) throws -> (Int32, Data) {
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = ["PATH": "/usr/bin:/bin", "LC_ALL": "C", "GIT_NO_LAZY_FETCH": "1", "GIT_TERMINAL_PROMPT": "0"]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, data)
    }
}
