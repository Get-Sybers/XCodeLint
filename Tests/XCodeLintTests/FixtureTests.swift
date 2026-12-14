import Foundation
import Testing

@testable import XCodeLint

struct FixtureTests {
  static let zones = [
    "design/", "epoch/", "samples/", "Kept.app/", "docs/Research/", "testdata/", "lib/testdata/",
  ]

  static let messages = [
    "identical to", ": missing", "not the MIT licence that README.md declares", "no 'Licence: MIT' line",
    "no ## [Unreleased] section", "tracking marker; record changes in CHANGELOG.md",
    "plan or status wording; docs state fact", "comment block longer than three lines",
    "sibling path dependency in a committed manifest", "get-prefixed function; name the verb of the work",
    "not a well-formed property list", "links to missing.md, which is not there",
    "names the path Sources/Gone/Gone.swift, which is not there", "sources names Gone.swift, which is not there",
  ]

  // A link may name any file of the tree, whether a rule reads it or not.
  static func render(_ tree: URL, paths: [String]) throws -> [Finding] {
    let repository = RepositoryPaths(try Fixture.paths(under: tree))
    return Rules.check(
      try RepositoryFiles.load(root: tree, paths: paths), try Fixture.settings(), repository: repository)
  }

  static func select(_ paths: [String]) throws -> [String] {
    RepositoryFiles.select(paths, skip: try Fixture.settings().skip)
  }

  @Test func theWholeOutputEqualsTheExpectedFile() throws {
    let tree = try Fixture.tree()
    let findings = try Self.render(tree, paths: Self.select(Fixture.paths(under: tree)))
    #expect(Data(Report.render(findings).utf8) == (try Fixture.expected()))
  }

  @Test func theCommandPrintsTheSameOutputFromTheFilesOfGit() throws {
    let copy = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(copy) }
    let root = copy.appending(path: "tree", directoryHint: .isDirectory)
    try FileManager.default.copyItem(at: Fixture.tree(), to: root)
    let environment = GitFilesTests.isolated()
    _ = try GitFiles.run(["init", "-q"], in: root, environment: environment)

    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: environment)
    #expect(outcome.status == 1)
    #expect(outcome.errors.isEmpty)
    #expect(Data(outcome.output.utf8) == (try Fixture.expected()))
  }

  @Test(arguments: messages) func theFixtureBreaksEveryRule(_ message: String) throws {
    let expected = String(decoding: try Fixture.expected(), as: UTF8.self)
    #expect(expected.split(separator: "\n").contains { $0.contains(message) })
  }

  @Test(arguments: zones) func anExemptZoneHoldsFilesThatWouldBeReported(_ zone: String) throws {
    let tree = try Fixture.tree()
    let everything = try Fixture.paths(under: tree).sorted()
    let findings = try Self.render(tree, paths: everything).map(\.description)
    #expect(findings.contains { $0.hasPrefix(zone) })
    let selected = try Self.select(everything)
    #expect(!selected.contains { $0.hasPrefix(zone) })
  }

  @Test func theFixtureHoldsTheFilesThatTheRulesLetThrough() throws {
    let tree = try Fixture.tree()
    let selected = try Self.select(try Fixture.paths(under: tree))
    for path in [
      "lib/empty_a.txt", "lib/empty_b.txt", "lib/x.golden", "lib/y.golden", "CHANGELOG.md", "docs/External/notes.md",
      "guide/two words.txt",
    ] {
      #expect(selected.contains(path))
    }
    let findings = try Self.render(tree, paths: selected).map(\.description)
    for path in [
      "lib/empty_a.txt", "lib/empty_b.txt", "lib/y.golden", "docs/External/notes.md", "guide/two words.txt",
    ] {
      #expect(!findings.contains { $0.hasPrefix(path) })
    }
    #expect(findings.filter { $0.hasPrefix("CHANGELOG.md:") } == ["CHANGELOG.md: no ## [Unreleased] section"])
  }
}
