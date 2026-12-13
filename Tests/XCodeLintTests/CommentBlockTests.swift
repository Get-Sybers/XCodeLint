import Testing

@testable import XCodeLint

struct CommentBlockTests {
  static let message = "comment block longer than three lines"

  static func hit(_ path: String, _ lines: Int...) -> [String] {
    lines.map { "\(path):\($0): \(message)" }
  }

  static func block(_ name: String, _ path: String, _ lines: [String], hits: [Int] = []) -> RuleCase {
    RuleCase(name, [LintFile(path, lines: lines)], hits.map { "\(path):\($0): \(message)" })
  }

  static let hash: [RuleCase] = [
    block("three_comments", "a.sh", ["# a", "# b", "# c"]),
    block("four_comments", "a.sh", ["# a", "# b", "# c", "# d"], hits: [4]),
    block("seven_comments_are_one_block", "a.sh", (1...7).map { "# \($0)" }, hits: [4]),
    block(
      "two_blocks", "a.sh", ["# a", "# b", "# c", "# d", "", "# a", "# b", "# c", "# d"], hits: [4, 9]),
    block("a_blank_line_ends_a_block", "a.sh", ["# a", "# b", "# c", "", "# d", "# e", "# f"]),
    block("a_line_of_code_ends_a_block", "a.sh", ["# a", "# b", "# c", "echo x", "# d", "# e", "# f"]),
    block("indented_comments_count", "a.sh", ["  # a", "\t# b", "    # c", "  # d"], hits: [4]),
    block("a_comment_after_code_is_not_a_block", "a.sh", ["x # a", "x # b", "x # c", "x # d"]),
    block("a_shebang_is_not_counted", "a.sh", ["#!/bin/sh", "# a", "# b", "# c"]),
    block("a_shebang_does_not_end_a_block", "a.sh", ["# a", "#!/x", "# b", "# c", "# d"], hits: [5]),
    block("a_shellcheck_directive_is_not_counted", "a.sh", ["# a", "# shellcheck disable=SC2016", "# b", "# c"]),
    block(
      "a_shellcheck_directive_does_not_end_a_block", "a.sh",
      ["# a", "# b", "# shellcheck disable=SC1", "# c", "# d"], hits: [5]),
    block("a_directive_may_hug_the_hash", "a.sh", ["#shellcheck source=x", "# a", "# b", "# c"]),
    block("a_yamllint_directive_is_not_counted", "a.yml", ["# yamllint disable-line rule:x", "# a", "# b", "# c"]),
    block("a_directive_needs_a_space_after_the_tool", "a.sh", ["# a", "# b", "# c", "# shellcheck"], hits: [4]),
    block("another_tool_is_not_a_directive", "a.sh", ["# a", "# b", "# c", "# pylint: disable=x"], hits: [4]),
    RuleCase("carriage_returns", [LintFile("a.sh", raw: "# a\r\n# b\r\n# c\r\n# d\r\n")], hit("a.sh", 4)),
    RuleCase("no_newline_at_the_end", [LintFile("a.sh", raw: "# a\n# b\n# c\n# d")], hit("a.sh", 4)),
    RuleCase("an_empty_file", [LintFile("a.sh", raw: "")]),
    block("a_yml_file", "a.yml", ["# a", "# b", "# c", "# d"], hits: [4]),
    block("a_yaml_file", "a.yaml", ["# a", "# b", "# c", "# d"], hits: [4]),
    block("a_text_file_is_not_checked", "a.txt", ["# a", "# b", "# c", "# d"]),
    block("a_markdown_file_is_not_checked", "a.md", ["# a", "# b", "# c", "# d"]),
    block("a_json_file_is_not_checked", "a.json", ["# a", "# b", "# c", "# d"]),
  ]

  static let swift: [RuleCase] = [
    block("swift_three_comments", "A.swift", ["// a", "// b", "// c"]),
    block("swift_four_comments", "A.swift", ["// a", "// b", "// c", "// d"], hits: [4]),
    block("swift_four_doc_comments", "A.swift", ["/// a", "/// b", "/// c", "/// d"], hits: [4]),
    block("swift_comments_of_both_kinds", "A.swift", ["// a", "/// b", "// c", "/// d"], hits: [4]),
    block("swift_three_doc_comments", "A.swift", ["/// a", "/// b", "/// c"]),
    block("swift_a_blank_line_ends_a_block", "A.swift", ["// a", "// b", "// c", "", "// d", "// e", "// f"]),
    block("swift_code_ends_a_block", "A.swift", ["// a", "// b", "// c", "let x = 1", "// d", "// e", "// f"]),
    block(
      "swift_a_block_in_a_function", "A.swift", ["func f() {", "  // a", "  // b", "  // c", "  // d", "}"], hits: [5]),
    block("swift_a_comment_after_code_is_not_a_block", "A.swift", ["x() // a", "x() // b", "x() // c", "x() // d"]),
    block(
      "swift_the_tools_version_is_not_counted", "Package.swift",
      ["// swift-tools-version: 6.4", "// a", "// b", "// c"]),
    block(
      "swift_the_tools_version_does_not_end_a_block", "Package.swift",
      ["// a", "// swift-tools-version: 6.4", "// b", "// c", "// d"], hits: [5]),
    block(
      "swift_a_tools_version_may_hug_the_slashes", "Package.swift",
      ["//swift-tools-version:5.9", "// a", "// b", "// c"]),
    block("swift_an_ignore_directive_is_not_counted", "A.swift", ["// swift-format-ignore", "// a", "// b", "// c"]),
    block(
      "swift_an_ignore_directive_with_rules_is_not_counted", "A.swift",
      ["// swift-format-ignore: NeverForceUnwrap", "// a", "// b", "// c"]),
    block(
      "swift_an_ignore_file_directive_is_not_counted", "A.swift",
      ["// swift-format-ignore-file", "// a", "// b", "// c"]),
    block("swift_a_swiftlint_directive_is_not_counted", "A.swift", ["// swiftlint:disable x", "// a", "// b", "// c"]),
    block("swift_a_sourcery_directive_is_not_counted", "A.swift", ["// sourcery: x", "// a", "// b", "// c"]),
    block(
      "swift_a_directive_in_prose_is_a_comment", "A.swift",
      ["// a", "// the swift-format-ignore rule", "// b", "// c"], hits: [4]),
    block(
      "swift_a_mark_is_a_comment", "A.swift", ["// MARK: - a", "// MARK: - b", "// MARK: - c", "// MARK: - d"],
      hits: [4]),
    block(
      "swift_a_hash_line_is_code", "A.swift", ["// a", "// b", "// c", "#if DEBUG", "// d", "// e", "// f", "#endif"]),
    block("swift_a_block_comment_is_not_a_line_comment", "A.swift", ["/* a */", "/* b */", "/* c */", "/* d */"]),
    block(
      "swift_two_blocks", "A.swift", ["// a", "// b", "// c", "// d", "x()", "// a", "// b", "// c", "// d"],
      hits: [4, 9]),
  ]

  @Test(arguments: hash + swift) func findsLongBlocks(_ testCase: RuleCase) {
    #expect(rendered(Rules.commentBlocks(testCase.files)) == testCase.expected)
  }
}
