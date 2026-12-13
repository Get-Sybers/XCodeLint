import Testing

@testable import XCodeLint

struct TrackingMarkerTests {
  static let message = "tracking marker; record changes in CHANGELOG.md"

  static func hit(_ path: String, _ lines: Int...) -> [String] {
    lines.map { "\(path):\($0): \(message)" }
  }

  static func marked(_ path: String, _ line: String) -> RuleCase {
    RuleCase("a_marker_in_" + path, [LintFile(path, line)], hit(path, 1))
  }

  static func unmarked(_ path: String, _ line: String) -> RuleCase {
    RuleCase("no_marker_checked_in_" + path, [LintFile(path, line)])
  }

  static func line(_ text: String, hits: Bool) -> RuleCase {
    RuleCase("the_line_" + text, [LintFile("a.sh", "# " + text)], hits ? hit("a.sh", 1) : [])
  }

  static let todo = Word.todo

  static let files: [RuleCase] = [
    marked("a.sh", "# \(todo): x"),
    marked("ci.yml", "# \(todo): x"),
    marked("ci.yaml", "# \(todo): x"),
    marked("x.toml", "# \(todo): x"),
    marked("x.json", "{\"a\": \"\(todo)\"}"),
    marked("upgrade.limits", "# \(todo): x"),
    marked("x.swift", "// \(todo): x"),
    marked("Sources/A/x.swift", "// \(todo): x"),
    marked(".gitignore", "# \(todo): x"),
    marked(".editorconfig", "# \(todo): x"),
    marked("README.md", "\(todo): x"),
    marked("AGENTS.md", "\(todo): x"),
    marked("docs/a.md", "\(todo): x"),
    unmarked("CHANGELOG.md", "\(todo): x"),
    unmarked("docs/External/a.md", "\(todo): x"),
    unmarked("NOTES.md", "\(todo): x"),
    unmarked("a.txt", "\(todo): x"),
    unmarked(".gitignore copy", "\(todo): x"),
    unmarked(".swift-format", "\(todo): x"),
    unmarked(".swift-format", "\(todo): x"),
  ]

  static let lines: [RuleCase] = [
    line(Word.todo, hits: true),
    line(Word.fixme, hits: true),
    line(Word.xxx, hits: true),
    line(Word.hack, hits: true),
    line("a \(todo)", hits: true),
    line("\(todo): x", hits: true),
    line("(\(todo))", hits: true),
    line("-\(todo)-", hits: true),
    line("\"\(todo)\"", hits: true),
    line("\(todo).", hits: true),
    line("#\(todo)", hits: true),
    line("//\(Word.xxx)", hits: true),
    line("\u{E9}\(todo)", hits: true),
    line("\(todo)s", hits: false),
    line("x\(todo)", hits: false),
    line("\(todo)_LIST", hits: false),
    line("_\(todo)", hits: false),
    line("\(Word.hack)(this)", hits: false),
    line("\(todo)(", hits: false),
    line("a.\(todo)", hits: false),
    line("\(Word.xxx)X", hits: false),
    line("X\(Word.xxx)", hits: false),
    line("\(todo)9", hits: false),
    line("9\(todo)", hits: false),
    line("XX", hits: false),
    line(todo.lowercased(), hits: false),
    line("TO DO", hits: false),
  ]

  static let others: [RuleCase] = [
    RuleCase("a_code_span_is_exempt", [LintFile("README.md", "`\(todo)` is a word")]),
    RuleCase("a_marker_after_a_code_span", [LintFile("README.md", "`x` \(todo)")], hit("README.md", 1)),
    RuleCase("a_lone_backtick_exempts_nothing", [LintFile("README.md", "`\(todo)")], hit("README.md", 1)),
    RuleCase("two_code_spans", [LintFile("README.md", "`a` `\(todo)` `b`")]),
    RuleCase("a_fence_does_not_exempt", [LintFile("README.md", lines: ["```", todo, "```"])], hit("README.md", 2)),
    RuleCase("one_finding_for_a_line", [LintFile("a.sh", "# \(todo) \(Word.fixme) \(Word.hack)")], hit("a.sh", 1)),
    RuleCase(
      "line_numbers", [LintFile("a.sh", lines: ["ok", "# \(todo)", "ok", "# \(Word.fixme)"])], hit("a.sh", 2, 4)),
    RuleCase("a_carriage_return_after_the_word", [LintFile("a.sh", raw: "# \(todo)\r\n")], hit("a.sh", 1)),
    RuleCase("no_newline_at_the_end", [LintFile("a.sh", raw: "# \(todo)")], hit("a.sh", 1)),
    RuleCase("an_empty_file", [LintFile("a.sh", raw: "")]),
    RuleCase(
      "code_comes_before_docs_each_in_byte_order",
      [
        LintFile("README.md", todo), LintFile("b.yml", "# \(todo)"), LintFile("AGENTS.md", todo),
        LintFile("a.sh", "# \(todo)"),
      ],
      hit("a.sh", 1) + hit("b.yml", 1) + hit("AGENTS.md", 1) + hit("README.md", 1)),
    RuleCase(
      "the_order_of_the_input_does_not_matter",
      [LintFile("b.sh", "# \(todo)"), LintFile("a.sh", "# \(todo)")], hit("a.sh", 1) + hit("b.sh", 1)),
  ]

  @Test(arguments: files + lines + others) func findsTheMarkers(_ testCase: RuleCase) {
    #expect(rendered(Rules.trackingMarkers(testCase.files, docs: Settings.sample.docs)) == testCase.expected)
  }
}
