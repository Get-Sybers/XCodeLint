import Foundation
import Testing

@testable import XCodeLint

struct GitFilesTests {
  struct Output: Sendable, CustomTestStringConvertible {
    let name: String
    let bytes: [UInt8]
    let paths: [String]

    init(_ name: String, _ bytes: [UInt8], _ paths: [String]) {
      self.name = name
      self.bytes = bytes
      self.paths = paths
    }

    var testDescription: String { name }
  }

  static let outputs: [Output] = [
    Output("nothing", [], []),
    Output("one_path", Array("a.txt\0".utf8), ["a.txt"]),
    Output("two_paths", Array("a.txt\0b c.txt\0".utf8), ["a.txt", "b c.txt"]),
    Output("a_path_with_non_ascii_letters", Array("\u{E9}\u{FC}.txt\0".utf8), ["\u{E9}\u{FC}.txt"]),
    Output("a_path_with_a_newline", Array("x\ny.txt\0".utf8), ["x\ny.txt"]),
    Output("a_path_with_a_quote", Array("a\"b.txt\0".utf8), ["a\"b.txt"]),
    Output("no_closing_separator", Array("a.txt\0b.txt".utf8), ["a.txt", "b.txt"]),
  ]

  @Test(arguments: outputs) func readsTheOutputOfLsFilesZ(_ output: Output) {
    #expect(GitFiles.parse(output.bytes) == output.paths)
  }

  static func isolated() -> [String: String] {
    var environment = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("GIT_") }
    environment["GIT_CONFIG_GLOBAL"] = "/dev/null"
    environment["GIT_CONFIG_NOSYSTEM"] = "1"
    // Git does not look for a repository in the temporary folder or above it, whatever the machine holds there.
    var ceiling = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().path(percentEncoded: false)
    if ceiling.count > 1 && ceiling.hasSuffix("/") {
      ceiling.removeLast()
    }
    environment["GIT_CEILING_DIRECTORIES"] = ceiling
    return environment
  }

  static func write(_ text: String, to path: String, in root: URL) throws {
    let url = root.appending(path: path, directoryHint: .notDirectory)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url)
  }

  @Test func listsTrackedAndUntrackedFilesAndLeavesOutTheIgnoredOnes() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    let environment = Self.isolated()
    let names = [
      "staged.txt", "gone.txt", "untracked.txt", "sub/inner.txt", "\u{E9} \u{FC}.txt", "a\"b.txt", "x\ny.txt",
    ]
    for name in names {
      try Self.write("text\n", to: name, in: root)
    }
    try Self.write("ignored\n", to: "ignored.log", in: root)
    try Self.write("*.log\n", to: ".gitignore", in: root)
    _ = try GitFiles.run(["init", "-q"], in: root, environment: environment)
    _ = try GitFiles.run(["add", "staged.txt", "gone.txt"], in: root, environment: environment)
    try FileManager.default.removeItem(at: root.appending(path: "gone.txt"))

    let paths = try GitFiles.paths(in: root, environment: environment)
    #expect(Set(paths) == Set(names + [".gitignore"]))
    let loaded = try RepositoryFiles.load(root: root, paths: RepositoryFiles.select(paths)).map(\.path)
    #expect(loaded == RepositoryFiles.select(names + [".gitignore"]).filter { $0 != "gone.txt" })
  }

  @Test func failsOutsideARepository() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    do {
      _ = try GitFiles.paths(in: root, environment: Self.isolated())
      Issue.record("git listed the files of a directory that is no repository")
    } catch let failure as GitFiles.Failure {
      #expect(failure.description.hasPrefix("git ls-files failed: fatal: not a git repository"))
    }
  }

  @Test func failsInAFolderThatDoesNotExist() {
    let root = FileManager.default.temporaryDirectory.appending(path: "XCodeLint-none-\(UUID().uuidString)")
    #expect(throws: GitFiles.Failure.self) {
      try GitFiles.paths(in: root, environment: Self.isolated())
    }
  }
}
