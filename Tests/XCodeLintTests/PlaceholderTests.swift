import Testing

@testable import XCodeLint

struct PlaceholderTests {
  // Built from parts so that this file holds no placeholder of its own.
  static let name = "<" + "#Name#" + ">"
  static let message = "an Xcode placeholder is left in the file"

  static let cases: [RuleCase] = [
    RuleCase(
      "a_module_map_from_a_template", [LintFile("a/module.modulemap", "module \(name) {", "}")],
      ["a/module.modulemap:1: \(message)"]),
    RuleCase("a_swift_file", [LintFile("A.swift", "let a = 1", "let b = \(name)")], ["A.swift:2: \(message)"]),
    RuleCase("a_build_settings_file", [LintFile("Base.xcconfig", "A = \(name)")], ["Base.xcconfig:1: \(message)"]),
    RuleCase("a_header", [LintFile("A.h", "#import \(name)")], ["A.h:1: \(message)"]),
    RuleCase("two_on_a_line_are_one_finding", [LintFile("A.swift", "\(name) \(name)")], ["A.swift:1: \(message)"]),
    RuleCase("a_doc_may_show_one", [LintFile("README.md", "Fill in \(name).")]),
    RuleCase("an_empty_pair_is_no_placeholder", [LintFile("A.swift", "let a = \"<" + "##" + ">\"")]),
    RuleCase("an_opening_alone", [LintFile("A.swift", "let a = \"<" + "#\"")]),
    RuleCase("a_closing_alone", [LintFile("A.swift", "let a = \"#" + ">\"")]),
    RuleCase("a_text_file_is_not_read", [LintFile("notes.txt", name)]),
  ]

  @Test(arguments: cases) func findsPlaceholders(_ testCase: RuleCase) {
    #expect(rendered(Rules.placeholders(testCase.files)) == testCase.expected)
  }
}
