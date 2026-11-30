import Foundation

func check(_ value: @autoclosure () throws -> Bool, _ description: String) throws {
    if try !value() { throw ReaderError("Check failed: " + description) }
}
let files = FileManager.default
let directory = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try files.createDirectory(at: directory, withIntermediateDirectories: false)
defer { try? files.removeItem(at: directory) }
let nested = directory.appendingPathComponent("a folder")
try files.createDirectory(at: nested, withIntermediateDirectories: false)
let file = nested.appendingPathComponent("- working [1].md"), other = directory.appendingPathComponent("earlier.md")
func write(_ text: String, to file: URL) throws { try text.write(to: file, atomically: true, encoding: .utf8) }
func git(_ args: [String]) throws {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
    process.arguments = ["-C", directory.path] + args
    process.standardOutput = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()
    try check(process.terminationStatus == 0, "Git fixture")
}
try write("first\nold\n", to: file)
try write("first\nold\n", to: other)
try check(MarkdownFile(file).unifiedDiff(against: other).isEmpty, "identical files")
do {
    _ = try MarkdownFile(file).unifiedDiff(against: nil)
    throw ReaderError("Git comparison should require a baseline")
} catch let error as ReaderError where error.message.hasPrefix("No Git HEAD") {}
try git(["init", "-q"])
try git(["add", "."])
try git(["-c", "user.name=Test", "-c", "user.email=test@localhost", "-c", "commit.gpgsign=false", "commit", "-qm", "baseline"])
try write("first\nstaged\n", to: file)
try git(["add", "."])
try write("first\nnew", to: file)
let loaded = try MarkdownFile(file)
for baseline in [nil, other] as [URL?] {
    let patch = try loaded.unifiedDiff(against: baseline)
    try check(patch.contains("-old\n+new") && !patch.contains("staged") && patch.contains("No newline"), "baseline to loaded file")
}
try check(MarkdownFile.decode(Data([0xef,0xbb,0xbf]) + Data("a\r\n".utf8)) == "a\r\n", "BOM and line endings")
try check(MarkdownFile.decode("Leaf 🍃".data(using: .utf16)!) == "Leaf 🍃", "UTF-16")
try check(MarkdownFile.decode(Data()) == "", "empty Markdown")
do {
    _ = try MarkdownFile.decode(Data([0xff,0x00]))
    throw ReaderError("Invalid data should be rejected")
} catch let error as ReaderError where error.message.contains("encoding") {}
try write("é\n", to: other)
try write("e\u{301}\n", to: file)
try check(!MarkdownFile(file).unifiedDiff(against: other).isEmpty, "byte-level Unicode changes")
print("Document decoding, file comparisons, staged changes and Git HEAD checks passed.")

func waitFor(_ condition: () -> Bool) throws {
    let timeout = Date().addingTimeInterval(3)
    while !condition() && Date() < timeout {
        RunLoop.main.run(until: Date().addingTimeInterval(0.025))
    }
    try check(condition(), "file monitor delivered a change")
}
var changes = 0
let monitor = FileMonitor(file) { changes += 1 }
try withExtendedLifetime(monitor) {
    try write("atomic replacement", to: file)
    try waitFor { changes == 1 }
    let handle = try FileHandle(forWritingTo: file)
    try handle.write(contentsOf: Data("edit".utf8))
    try handle.close()
    try waitFor { changes == 2 }
    try files.removeItem(at: file)
    try waitFor { changes == 3 }
    try write("recreated", to: file)
    try waitFor { changes == 4 }
    _ = try MarkdownFile(file)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    try check(changes == 4, "reading a file must not trigger another reload")
}
print("File monitoring passed for atomic saves, in-place writes, deletion and recreation.")
