import Foundation
import Testing

@testable import XCodeLint

struct SelectionTests {
  struct Path: Sendable, CustomTestStringConvertible {
    let path: String
    let exempt: Bool

    init(_ path: String, _ exempt: Bool) {
      self.path = path
      self.exempt = exempt
    }

    var testDescription: String { path }
  }

  static let paths: [Path] = [
    Path("testdata/a.txt", true),
    Path("lib/testdata/a.txt", true),
    Path("lib/testdata/deep/a.txt", true),
    Path("Tests/XCodeLintTests/testdata/tree/a.txt", true),
    Path("testdata", false),
    Path("lib/testdata", false),
    Path("mytestdata/a.txt", false),
    Path("testdata2/a.txt", false),
    Path("Testdata/a.txt", false),
    Path("lib/testdata.txt", false),
    Path("design/a.txt", true),
    Path("design/deep/a.txt", true),
    Path("design", false),
    Path("designs/a.txt", false),
    Path("lib/design/a.txt", false),
    Path("epoch/a.txt", true),
    Path("samples/sample-manuscripts/a.txt", true),
    Path("Kept.app/Contents/a.txt", true),
    Path("kept.app/a.txt", false),
    Path("Kept.app", false),
    Path("docs/Research/a.txt", true),
    Path("docs/Research", false),
    Path("docs/Research.png", false),
    Path("docs/other/a.txt", false),
    Path("lib/docs/Research/a.txt", false),
    Path("archive/a.txt", true),
    Path("archive/deep/a.txt", true),
    Path("archive", false),
    Path("archives/a.txt", false),
    Path("lib/archive/a.txt", false),
    Path("docs/Signalling/a.md", true),
    Path("docs/signalling/a.md", false),
    Path("docs/Resources/world-building/a.pdf", true),
    Path("docs/Resources", false),
    Path("docs/tuning-plan.md", true),
    Path("docs/tuning.md", false),
    Path("lib/docs/tuning-plan.md", false),
    Path("README.md", false),
    Path("Sources/A/Resources/a.json", false),
  ]

  @Test(arguments: paths) func knowsTheExemptZones(_ path: Path) {
    #expect(RepositoryFiles.isExempt(path.path, skip: Settings.sample.skip) == path.exempt)
  }

  @Test func selectsInByteOrderWithoutRepeatsOrExemptPaths() {
    let selected = RepositoryFiles.select(
      [
        "b.txt", "design/x", "a.txt", "B.txt", "a.txt", "lib/testdata/y", "\u{E9}.txt",
      ], skip: Settings.sample.skip)
    #expect(selected == ["B.txt", "a.txt", "b.txt", "\u{E9}.txt"])
  }

  @Test func skipsNothingButFixturesByDefault() {
    #expect(RepositoryFiles.select(["design/x", "lib/testdata/y", "a.txt"]) == ["a.txt", "design/x"])
  }

  @Test func selectsNothingFromNothing() {
    #expect(RepositoryFiles.select([]).isEmpty)
  }

  struct Loaded {
    let root: URL

    init() throws {
      root = try TemporaryDirectory.make()
      let manager = FileManager.default
      try Data("text\n".utf8).write(to: root.appending(path: "file.txt"))
      try Data().write(to: root.appending(path: "empty.txt"))
      try Data([0xFF, 0x00, 0x80]).write(to: root.appending(path: "binary.bin"))
      try manager.createDirectory(at: root.appending(path: "folder"), withIntermediateDirectories: true)
      try Data("inner\n".utf8).write(to: root.appending(path: "folder/inner.txt"))
      try manager.createSymbolicLink(
        atPath: root.appending(path: "link.txt").path(percentEncoded: false), withDestinationPath: "file.txt")
      try manager.createSymbolicLink(
        atPath: root.appending(path: "folder-link").path(percentEncoded: false), withDestinationPath: "folder")
      try manager.createSymbolicLink(
        atPath: root.appending(path: "broken-link").path(percentEncoded: false), withDestinationPath: "nowhere")
    }
  }

  @Test func loadsRegularFilesAndLinksToThemAndSkipsTheRest() throws {
    let loaded = try Loaded()
    defer { TemporaryDirectory.remove(loaded.root) }
    let names = [
      "file.txt", "empty.txt", "binary.bin", "folder", "folder/inner.txt", "link.txt", "folder-link", "broken-link",
      "deleted.txt",
    ]
    let files = try RepositoryFiles.load(root: loaded.root, paths: names)
    #expect(files.map(\.path) == ["file.txt", "empty.txt", "binary.bin", "folder/inner.txt", "link.txt"])
    #expect(
      files.map(\.bytes) == [
        Array("text\n".utf8), [], [0xFF, 0x00, 0x80], Array("inner\n".utf8), Array("text\n".utf8),
      ])
    #expect(files.map(\.isSymbolicLink) == [false, false, false, false, true])
  }

  @Test(.enabled(if: geteuid() != 0)) func reportsAFileThatCannotBeRead() throws {
    let loaded = try Loaded()
    defer { TemporaryDirectory.remove(loaded.root) }
    let path = loaded.root.appending(path: "file.txt").path(percentEncoded: false)
    try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: path)
    #expect(throws: RepositoryFiles.Unreadable(path: "file.txt")) {
      try RepositoryFiles.load(root: loaded.root, paths: ["file.txt"])
    }
  }
}
