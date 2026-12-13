import Foundation
import Testing

@testable import XCodeLint

struct PlanWordingTests {
  static let message = "plan or status wording; docs state fact"

  static func hit(_ path: String, _ lines: Int...) -> [String] {
    lines.map { "\(path):\($0): \(message)" }
  }

  static func line(_ text: String, hits: Bool) -> RuleCase {
    RuleCase("the_line_" + text, [LintFile("README.md", text)], hits ? hit("README.md", 1) : [])
  }

  static let phrases = [
    "will", "roadmap", "tbd", "wip", "not yet", "coming soon", "planned", "in progress", "future work",
    "to be added", "to be done", "to be decided",
  ]

  static let words: [RuleCase] =
    phrases.flatMap { phrase in
      [
        line("It is \(phrase) here.", hits: true),
        line(phrase.uppercased(), hits: true),
        line(phrase.capitalized, hits: true),
      ]
    } + [
      line("(will)", hits: true),
      line("will, and", hits: true),
      line("will_do", hits: true),
      line("_will", hits: true),
      line("a willow", hits: false),
      line("a windmill", hits: false),
      line("goodwill", hits: false),
      line("willing", hits: false),
      line("will2", hits: false),
      line("2will", hits: false),
      line("wipe", hits: false),
      line("swipe", hits: false),
      line("tbdx", hits: false),
      line("notyet", hits: false),
      line("not  yet", hits: false),
      line("not-yet", hits: false),
      line("unplanned", hits: false),
      line("planning", hits: false),
      line("in-progress", hits: false),
      line("to be added", hits: true),
      line("to be adder", hits: false),
      line("to be", hits: false),
    ]

  static let tickBoxes: [RuleCase] = [
    line("- [ ] a", hits: true),
    line("* [x] a", hits: true),
    line("- [X] a", hits: true),
    line("  - [ ] nested", hits: true),
    line("\t- [ ] tab", hits: true),
    line("- [ ]a", hits: true),
    line("- [] a", hits: false),
    line("+ [ ] a", hits: false),
    line("-[ ] a", hits: false),
    line("- [y] a", hits: false),
    line("1. [ ] a", hits: false),
    line("a - [ ] b", hits: false),
    line("`- [ ] a`", hits: false),
    line("- [ ", hits: false),
  ]

  static let others: [RuleCase] = [
    RuleCase("a_fenced_block_is_exempt", [LintFile("README.md", lines: ["```text", "will", "- [ ] a", "```"])]),
    RuleCase("an_info_string_is_part_of_the_fence", [LintFile("README.md", lines: ["```will", "x", "```"])]),
    RuleCase(
      "the_text_after_a_fence_is_checked", [LintFile("README.md", lines: ["```", "x", "```", "will"])],
      hit("README.md", 4)),
    RuleCase("an_open_fence_exempts_the_rest", [LintFile("README.md", lines: ["```", "will", "will"])]),
    RuleCase(
      "two_fenced_blocks",
      [LintFile("README.md", lines: ["```", "a", "```", "will", "```", "b", "```", "will"])], hit("README.md", 4, 8)),
    RuleCase(
      "a_fence_of_four_backticks_opens_and_closes",
      [LintFile("README.md", lines: ["````", "will", "````", "will"])], hit("README.md", 4)),
    RuleCase(
      "an_indented_fence_opens_nothing", [LintFile("README.md", lines: ["  ```", "will"])], hit("README.md", 2)),
    RuleCase(
      "a_tilde_fence_opens_nothing", [LintFile("README.md", lines: ["~~~", "will", "~~~"])], hit("README.md", 2)),
    RuleCase("a_code_span_is_exempt", [LintFile("README.md", "`will` and `tbd`")]),
    RuleCase("text_after_a_code_span", [LintFile("README.md", "`will` and will")], hit("README.md", 1)),
    RuleCase("a_lone_backtick_exempts_nothing", [LintFile("README.md", "`will")], hit("README.md", 1)),
    RuleCase("one_finding_for_a_line", [LintFile("README.md", "will tbd wip - [ ]")], hit("README.md", 1)),
    RuleCase(
      "line_numbers", [LintFile("README.md", lines: ["fact", "will", "fact", "tbd"])], hit("README.md", 2, 4)),
    RuleCase("a_carriage_return", [LintFile("README.md", raw: "It will change.\r\n")], hit("README.md", 1)),
    RuleCase("no_newline_at_the_end", [LintFile("README.md", raw: "will")], hit("README.md", 1)),
    RuleCase("an_empty_file", [LintFile("README.md", raw: "")]),
    RuleCase("the_agents_guide_is_a_doc", [LintFile("AGENTS.md", "will")], hit("AGENTS.md", 1)),
    RuleCase("a_file_of_docs_is_a_doc", [LintFile("docs/a.md", "will")], hit("docs/a.md", 1)),
    RuleCase("the_changelog_is_not_a_doc", [LintFile("CHANGELOG.md", "will")]),
    RuleCase("a_folder_of_docs_is_not_read", [LintFile("docs/External/a.md", "will")]),
    RuleCase("a_text_file_of_docs_is_not_a_doc", [LintFile("docs/a.txt", "will")]),
    RuleCase("a_file_without_a_name_is_not_a_doc", [LintFile("docs/.md", "will")]),
    RuleCase("another_markdown_file_is_not_a_doc", [LintFile("NOTES.md", "will")]),
    RuleCase("a_readme_in_a_folder_is_not_a_doc", [LintFile("lib/README.md", "will")]),
    RuleCase(
      "docs_come_in_byte_order",
      [LintFile("docs/a.md", "will"), LintFile("README.md", "will"), LintFile("AGENTS.md", "will")],
      hit("AGENTS.md", 1) + hit("README.md", 1) + hit("docs/a.md", 1)),
  ]

  @Test(arguments: words + tickBoxes + others) func findsPlanAndStatusWording(_ testCase: RuleCase) {
    #expect(rendered(Rules.planWording(testCase.files, docs: Settings.sample.docs)) == testCase.expected)
  }
}
