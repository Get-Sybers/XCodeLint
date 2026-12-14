import Foundation
import Testing

@testable import XCodeLint

struct RepositoryPathsTests {
  struct Resolution: Sendable, CustomTestStringConvertible {
    let path: String
    let folder: String
    let resolved: String?

    init(_ path: String, from folder: String, _ resolved: String?) {
      self.path = path
      self.folder = folder
      self.resolved = resolved
    }

    var testDescription: String { "\(folder) \(path)" }
  }

  static let resolutions: [Resolution] = [
    Resolution("a.md", from: "", "a.md"),
    Resolution("a.md", from: "docs", "docs/a.md"),
    Resolution("b/a.md", from: "docs/deep", "docs/deep/b/a.md"),
    Resolution("../a.md", from: "docs", "a.md"),
    Resolution("../../a.md", from: "docs/deep", "a.md"),
    Resolution("./a/./b.md", from: "docs", "docs/a/b.md"),
    Resolution("a//b.md", from: "", "a/b.md"),
    Resolution("a/", from: "docs", "docs/a"),
    Resolution(".", from: "docs", "docs"),
    Resolution("..", from: "docs", ""),
    Resolution("/a.md", from: "docs/deep", "a.md"),
    Resolution("/../a.md", from: "docs", nil),
    Resolution("../a.md", from: "", nil),
    Resolution("../../a.md", from: "docs", nil),
    Resolution("a.md", from: "Sources/", "Sources/a.md"),
  ]

  @Test(arguments: resolutions) func resolvesAPathFromAFolder(_ resolution: Resolution) {
    #expect(RepositoryPaths.resolve(resolution.path, from: resolution.folder) == resolution.resolved)
  }

  static let paths = RepositoryPaths(["README.md", "docs/guide.md", "Sources/Kit/Thing.swift"], opaque: ["Vendor/Kit"])

  struct Presence: Sendable, CustomTestStringConvertible {
    let path: String
    let isThere: Bool

    init(_ path: String, _ isThere: Bool) {
      self.path = path
      self.isThere = isThere
    }

    var testDescription: String { path }
  }

  static let presences: [Presence] = [
    Presence("", true),
    Presence("README.md", true),
    Presence("docs", true),
    Presence("docs/guide.md", true),
    Presence("Sources/Kit", true),
    Presence("Vendor", true),
    Presence("Vendor/Kit", true),
    Presence("Vendor/Kit/README.md", true),
    Presence("Vendor/Kit/a/b.swift", true),
    Presence("readme.md", false),
    Presence("docs/gone.md", false),
    Presence("Sources/Ki", false),
    Presence("Vendor/Other.md", false),
    Presence("README.md/a", false),
    Presence("docs/guide", false),
  ]

  @Test(arguments: presences) func knowsWhatIsThere(_ presence: Presence) {
    #expect(Self.paths.contains(presence.path) == presence.isThere)
  }

  @Test func aRootWithAStarStandsForEachFolderThatFillsIt() {
    let paths = RepositoryPaths(["Modules/B/a.swift", "Modules/A/Resources/x.json", "Modules/a.swift", "Other/C/a.md"])
    #expect(paths.roots("Modules/*") == ["Modules/A", "Modules/B"])
    #expect(paths.roots("*/*/Resources/") == ["Modules/A/Resources"])
    #expect(paths.roots("*") == ["Modules", "Other"])
    #expect(paths.roots("Gone/*").isEmpty)
    #expect(paths.roots("Modules") == ["Modules"])
  }

  @Test func readsWhatGitListsThatIsOnTheDisk() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    try GitFilesTests.write("text\n", to: "a/file.txt", in: root)
    try FileManager.default.createDirectory(
      at: root.appending(path: "Vendor/Kit/docs"), withIntermediateDirectories: true)
    try GitFilesTests.write("text\n", to: "Nested/Repo/README.md", in: root)
    let paths = RepositoryPaths.scan(root: root, paths: ["a/file.txt", "deleted.txt", "Vendor/Kit", "Nested/Repo/"])
    #expect(paths.contains("a/file.txt"))
    #expect(!paths.contains("deleted.txt"))
    #expect(paths.contains("Vendor/Kit/docs/README.md"))
    #expect(paths.contains("Nested/Repo/README.md"))
    #expect(!paths.contains("a/file.txt/b"))
  }
}
