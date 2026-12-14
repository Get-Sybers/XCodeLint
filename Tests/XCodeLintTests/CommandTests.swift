import Foundation
import Testing

@testable import XCodeLint

struct CommandTests {
  struct Rendering: Sendable, CustomTestStringConvertible {
    let name: String
    let findings: [Finding]
    let text: String

    init(_ name: String, _ findings: [Finding], _ text: String) {
      self.name = name
      self.findings = findings
      self.text = text
    }

    var testDescription: String { name }
  }

  static let renderings: [Rendering] = [
    Rendering("a_clean_tree_prints_nothing", [], ""),
    Rendering(
      "a_finding_without_a_line", [Finding(path: "LICENSE", message: "missing")],
      "LICENSE: missing\nXCodeLint: 1 failure(s)\n"),
    Rendering(
      "a_finding_with_a_line", [Finding(path: "a.sh", line: 4, message: "comment block longer than three lines")],
      "a.sh:4: comment block longer than three lines\nXCodeLint: 1 failure(s)\n"),
    Rendering(
      "two_findings", [Finding(path: "a", message: "m"), Finding(path: "b", line: 2, message: "n")],
      "a: m\nb:2: n\nXCodeLint: 2 failure(s)\n"),
  ]

  @Test(arguments: renderings) func rendersTheFindings(_ rendering: Rendering) {
    #expect(Report.render(rendering.findings) == rendering.text)
  }

  static let environment = GitFilesTests.isolated()

  static func repository(_ files: [String: String]) throws -> URL {
    let root = try TemporaryDirectory.make()
    for (path, text) in files {
      try GitFilesTests.write(text, to: path, in: root)
    }
    _ = try GitFiles.run(["init", "-q"], in: root, environment: environment)
    return root
  }

  static let clean = [
    "LICENSE": "MIT License\n\nText\n",
    "README.md": "# Title\n\nLicence: MIT.\n",
    "CHANGELOG.md": "# Changelog\n\n## [Unreleased]\n",
    "AGENTS.md": "# Guide\n",
    ".gitignore": ".build/\n",
    "Package.resolved": "{}\n",
    ".xcodelint.json": Settings.sampleJSON,
  ]

  @Test func aCleanRepositoryPrintsNothingAndExitsWithZero() throws {
    let root = try Self.repository(Self.clean)
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(outcome == LintCommand.Outcome(status: 0, output: "", errors: ""))
  }

  @Test func aFindingExitsWithOne() throws {
    let root = try Self.repository(Self.clean.filter { $0.key != "AGENTS.md" })
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(
      outcome == LintCommand.Outcome(status: 1, output: "AGENTS.md: missing\nXCodeLint: 1 failure(s)\n", errors: ""))
  }

  @Test func theRootDefaultsToTheCurrentDirectoryAndMayBeRelative() throws {
    let root = try Self.repository(
      Self.clean.merging(["sub/note.md": "text\n", "sub/.xcodelint.json": "{ \"required\": [\"LICENSE\"] }\n"]) { $1 })
    defer { TemporaryDirectory.remove(root) }
    let here = LintCommand.run(
      arguments: [], currentDirectory: root.path(percentEncoded: false), environment: Self.environment)
    let dot = LintCommand.run(
      arguments: ["."], currentDirectory: root.path(percentEncoded: false), environment: Self.environment)
    #expect(here == dot)
    #expect(here.status == 0)
    let below = LintCommand.run(
      arguments: ["sub"], currentDirectory: root.path(percentEncoded: false), environment: Self.environment)
    #expect(below.status == 1)
    #expect(below.output.hasPrefix("LICENSE: missing\n"))
  }

  @Test func aRepositoryWithoutSettingsIsLintedWithTheDefaults() throws {
    let root = try Self.repository(["README.md": "# Title\n"])
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(outcome == LintCommand.Outcome(status: 0, output: "", errors: ""))
  }

  @Test(arguments: ["{", "{ \"skips\": [] }", "{ \"docs\": \"README.md\" }"])
  func settingsThatCannotBeReadExitWithTwo(_ text: String) throws {
    let root = try Self.repository(Self.clean.merging([".xcodelint.json": text]) { $1 })
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(outcome.status == 2)
    #expect(outcome.output.isEmpty)
    #expect(outcome.errors.hasPrefix("XCodeLint: .xcodelint.json: "))
  }

  @Test func theSettingsMayComeFromAnotherFile() throws {
    var files = Self.clean.filter { $0.key != ".xcodelint.json" && $0.key != "AGENTS.md" }
    files["Configuration/xcodelint.json"] = Settings.sampleJSON
    let root = try Self.repository(files)
    defer { TemporaryDirectory.remove(root) }
    let path = root.path(percentEncoded: false)
    let named = LintCommand.run(
      arguments: ["--settings", "Configuration/xcodelint.json", path], currentDirectory: "/",
      environment: Self.environment)
    #expect(
      named == LintCommand.Outcome(status: 1, output: "AGENTS.md: missing\nXCodeLint: 1 failure(s)\n", errors: ""))
    let unnamed = LintCommand.run(arguments: [path], currentDirectory: "/", environment: Self.environment)
    #expect(unnamed == LintCommand.Outcome(status: 0, output: "", errors: ""))
  }

  @Test func aNamedSettingsFileThatIsMissingExitsWithTwo() throws {
    let root = try Self.repository(Self.clean)
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: ["--settings", "nowhere.json", root.path(percentEncoded: false)], currentDirectory: "/",
      environment: Self.environment)
    #expect(
      outcome
        == LintCommand.Outcome(status: 2, output: "", errors: "XCodeLint: nowhere.json: no such settings file\n"))
  }

  @Test func aNamedSettingsFileIsNamedInItsError() throws {
    let root = try Self.repository(Self.clean.merging(["Configuration/xcodelint.json": "{ \"skips\": [] }"]) { $1 })
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: ["--settings", "Configuration/xcodelint.json", root.path(percentEncoded: false)],
      currentDirectory: "/", environment: Self.environment)
    #expect(
      outcome
        == LintCommand.Outcome(
          status: 2, output: "", errors: "XCodeLint: Configuration/xcodelint.json: unknown key 'skips'\n"))
  }

  // The paths of the repository are what git lists and the disk holds, skipped or not.
  @Test func aLinkIsReadAgainstThePathsOfTheRepository() throws {
    var files = Self.clean
    files[".xcodelint.json"] = #"{ "required": ["LICENSE"], "skip": ["archive/"] }"#
    files["README.md"] = "Licence: MIT.\n\n[Old](archive/old.md), [deleted](deleted.md), [kept](AGENTS.md)\n"
    files["archive/old.md"] = "[Gone](gone.md)\n"
    files["deleted.md"] = "Deleted.\n"
    let root = try Self.repository(files)
    defer { TemporaryDirectory.remove(root) }
    _ = try GitFiles.run(["add", "deleted.md"], in: root, environment: Self.environment)
    try FileManager.default.removeItem(at: root.appending(path: "deleted.md"))
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(
      outcome
        == LintCommand.Outcome(
          status: 1, output: "README.md:3: links to deleted.md, which is not there\nXCodeLint: 1 failure(s)\n",
          errors: ""))
  }

  @Test(arguments: [["--settings"], ["--settings", "a.json", "b", "c"], ["a", "--settings", "b.json"]])
  func aMisplacedOrIncompleteOptionIsAUsageError(_ arguments: [String]) {
    let outcome = LintCommand.run(arguments: arguments, currentDirectory: "/")
    #expect(outcome == LintCommand.Outcome(status: 2, output: "", errors: LintCommand.usage + "\n"))
  }

  @Test func moreThanOneArgumentIsAUsageError() {
    let outcome = LintCommand.run(arguments: ["a", "b"], currentDirectory: "/")
    #expect(outcome == LintCommand.Outcome(status: 2, output: "", errors: LintCommand.usage + "\n"))
  }

  @Test(arguments: ["-h", "--help"]) func helpPrintsTheUsage(_ flag: String) {
    let outcome = LintCommand.run(arguments: [flag], currentDirectory: "/")
    #expect(outcome == LintCommand.Outcome(status: 0, output: LintCommand.usage + "\n", errors: ""))
  }

  @Test func aRootThatIsNotAFolderExitsWithTwo() {
    let outcome = LintCommand.run(arguments: ["no-such-folder"], currentDirectory: "/")
    #expect(
      outcome == LintCommand.Outcome(status: 2, output: "", errors: "XCodeLint: no-such-folder: not a directory\n"))
  }

  @Test func aFolderThatIsNoRepositoryExitsWithTwo() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    let outcome = LintCommand.run(
      arguments: [root.path(percentEncoded: false)], currentDirectory: "/", environment: Self.environment)
    #expect(outcome.status == 2)
    #expect(outcome.output.isEmpty)
    #expect(outcome.errors.hasPrefix("XCodeLint: git ls-files failed: fatal: not a git repository"))
  }
}
