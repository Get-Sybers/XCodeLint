import Testing

@testable import XCodeLint

struct CodeSpanPathTests {
  struct Judgement: Sendable, CustomTestStringConvertible {
    let text: String
    let isPath: Bool

    init(_ text: String, _ isPath: Bool) {
      self.text = text
      self.isPath = isPath
    }

    var testDescription: String { text }
  }

  static let judgements: [Judgement] = [
    Judgement("Sources/A/Thing.swift", true),
    Judgement("Sources/A/Thing+Parts.swift", true),
    Judgement("docs/world-model/", true),
    Judgement(".github/workflows/ci.yml", true),
    Judgement("../scripts/check.py", true),
    Judgement("./docs/a.md", true),
    Judgement("Package@swift-6.0.swift/../a/b.md", true),
    Judgement("a/b.tar.gz", true),
    Judgement("docs/\u{E9}t\u{E9}.md", true),
    Judgement("Resources/model.goldens.json", true),
    Judgement("Package.swift", false),
    Judgement("docs/", false),
    Judgement("origin/main", false),
    Judgement("Sources/WorldModel", false),
    Judgement("text/html", false),
    Judgement("slvr-tongues/1", false),
    Judgement("v1/2.0", false),
    Judgement("a/.gitignore", false),
    Judgement("a/b.", false),
    Judgement("a/b.c-d", false),
    Judgement("Foo/bar(_:)", false),
    Judgement("https://example.com/a.md", false),
    Judgement("doc:Article/a.md", false),
    Judgement("/usr/bin/env", false),
    Judgement("~/Library/a.plist", false),
    Judgement("Tests/<Target>Tests/testdata/", false),
    Judgement("Sources/*/Resources/", false),
    Judgement("schemas/{version}/a.json", false),
    Judgement("$HOME/a/b.md", false),
    Judgement("a/\u{2026}/b.md", false),
    Judgement("a \u{2014} b/c.md", false),
    Judgement("a b/c.md", false),
    Judgement("a//b.md", false),
    Judgement("///", false),
    Judgement("a\\b/c.md", false),
    Judgement("x = a/b.md", false),
    Judgement("", false),
  ]

  @Test(arguments: judgements) func tellsAPathFromCode(_ judgement: Judgement) {
    #expect(Rules.isRepositoryPath(judgement.text) == judgement.isPath)
  }

  static func hit(_ path: String, _ line: Int, _ named: String) -> String {
    "\(path):\(line): names the path \(named), which is not there"
  }

  static let thing = LintFile("Sources/Kit/Thing.swift", "struct Thing {}")
  static let model = LintFile("Sources/Kit/Resources/model.json", "{}")

  static let cases: [RuleCase] = [
    RuleCase("a_path_from_the_root", [LintFile("README.md", "`Sources/Kit/Thing.swift`"), thing]),
    RuleCase("a_folder_from_the_root", [LintFile("README.md", "`Sources/Kit/`"), thing]),
    RuleCase("a_path_from_the_folder_of_the_file", [LintFile("Sources/README.md", "`Kit/Thing.swift`"), thing]),
    RuleCase("a_path_up_from_the_folder", [LintFile("docs/a.md", "`../Sources/Kit/Thing.swift`"), thing]),
    RuleCase(
      "a_stale_path", [LintFile("README.md", "The type is in `Sources/Gone/Thing.swift`.")],
      [hit("README.md", 1, "Sources/Gone/Thing.swift")]),
    RuleCase(
      "a_stale_folder", [LintFile("README.md", "The lists are in `docs/Signalling/lists/`.")],
      [hit("README.md", 1, "docs/Signalling/lists/")]),
    RuleCase(
      "a_path_that_climbs_too_little", [LintFile("docs/deep/a.md", "`../Sources/Kit/Thing.swift`"), thing],
      [hit("docs/deep/a.md", 1, "../Sources/Kit/Thing.swift")]),
    RuleCase("a_path_out_of_the_repository", [LintFile("README.md", "`../Other/Package.swift`")]),
    RuleCase("code_that_is_no_path", [LintFile("README.md", "`origin/main`, `a / b`, `Sources/*/Resources/` and `x`")]),
    RuleCase("a_symbol_link_of_two_backticks", [LintFile("README.md", "``Sources/Gone/Thing.swift``")]),
    RuleCase("a_fenced_block", [LintFile("README.md", lines: ["```", "`Sources/Gone/Thing.swift`", "```"])]),
    RuleCase(
      "a_span_on_a_later_line", [LintFile("README.md", lines: ["Text", "and `Sources/Gone/Thing.swift`"])],
      [hit("README.md", 2, "Sources/Gone/Thing.swift")]),
    RuleCase(
      "a_span_over_two_lines_is_read_with_a_space", [LintFile("README.md", lines: ["`Sources/Gone/", "Thing.swift`"])]),
    RuleCase(
      "the_text_of_a_link", [LintFile("README.md", "[`Sources/Gone/Thing.swift`](Sources/Kit/Thing.swift)"), thing],
      [hit("README.md", 1, "Sources/Gone/Thing.swift")]),
    RuleCase(
      "the_changelog_names_paths_as_they_were", [LintFile("CHANGELOG.md", "- Moved `Sources/Gone/Thing.swift`.")]),
    RuleCase(
      "any_markdown_file", [LintFile("lib/notes.md", "`Sources/Gone/Thing.swift`")],
      [hit("lib/notes.md", 1, "Sources/Gone/Thing.swift")]),
    RuleCase("a_text_file_is_not_read", [LintFile("notes.txt", "`Sources/Gone/Thing.swift`")]),
  ]

  @Test(arguments: cases) func findsStalePaths(_ testCase: RuleCase) {
    let repository = RepositoryPaths(testCase.files.map(\.path))
    #expect(
      rendered(Rules.codeSpanPaths(testCase.files, reading: nil, roots: [], repository: repository))
        == testCase.expected)
  }

  struct Rooted: Sendable, CustomTestStringConvertible {
    let name: String
    let roots: [String]
    let span: String
    let isThere: Bool

    init(_ name: String, _ roots: [String], _ span: String, _ isThere: Bool) {
      self.name = name
      self.roots = roots
      self.span = span
      self.isThere = isThere
    }

    var testDescription: String { name }
  }

  static let rooted: [Rooted] = [
    Rooted("without_a_root", [], "Kit/Thing.swift", false),
    Rooted("under_a_root", ["Sources"], "Kit/Thing.swift", true),
    Rooted("under_a_root_that_ends_in_a_slash", ["Sources/"], "Kit/Thing.swift", true),
    Rooted("under_the_second_root", ["Tests", "Sources"], "Kit/Resources/model.json", true),
    Rooted("not_under_the_root", ["Sources"], "Kit/Gone.swift", false),
    Rooted("under_each_folder_of_a_root", ["Sources/*"], "Resources/model.json", true),
    Rooted("a_star_fills_one_folder", ["*"], "Resources/model.json", false),
    Rooted("a_star_that_matches_no_folder", ["Tests/*"], "Resources/model.json", false),
  ]

  @Test(arguments: rooted) func readsPathsUnderTheRoots(_ rooted: Rooted) {
    let files = [LintFile("docs/a.md", "`\(rooted.span)`"), Self.thing, Self.model]
    let findings = Rules.codeSpanPaths(
      files, reading: nil, roots: rooted.roots, repository: RepositoryPaths(files.map(\.path)))
    #expect(findings.isEmpty == rooted.isThere)
  }

  @Test func theSettingsNameTheFilesThatAreRead() {
    let files = [
      LintFile("README.md", "`Sources/Gone/a.swift`"), LintFile("docs/a.md", "`Sources/Gone/b.swift`"),
      LintFile("CHANGELOG.md", "`Sources/Gone/c.swift`"),
    ]
    let repository = RepositoryPaths(files.map(\.path))
    #expect(
      rendered(Rules.codeSpanPaths(files, reading: ["docs/", "CHANGELOG.md"], roots: [], repository: repository)) == [
        Self.hit("CHANGELOG.md", 1, "Sources/Gone/c.swift"), Self.hit("docs/a.md", 1, "Sources/Gone/b.swift"),
      ])
    #expect(Rules.codeSpanPaths(files, reading: [], roots: [], repository: repository).isEmpty)
  }
}
