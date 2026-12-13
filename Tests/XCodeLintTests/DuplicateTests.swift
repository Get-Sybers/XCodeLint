import Testing

@testable import XCodeLint

struct DuplicateTests {
  static let cases: [RuleCase] = [
    RuleCase(
      "two_identical_files", [LintFile("a.txt", "same"), LintFile("b.txt", "same")], ["b.txt: identical to a.txt"]),
    RuleCase(
      "three_identical_files_name_the_first",
      [LintFile("a.txt", "same"), LintFile("b.txt", "same"), LintFile("c.txt", "same")],
      ["b.txt: identical to a.txt", "c.txt: identical to a.txt"]),
    RuleCase("files_that_differ", [LintFile("a.txt", "one"), LintFile("b.txt", "two")]),
    RuleCase(
      "files_that_differ_by_a_final_newline", [LintFile("a.txt", raw: "same"), LintFile("b.txt", raw: "same\n")]),
    RuleCase("empty_files_are_exempt", [LintFile("a.txt", raw: ""), LintFile("b.txt", raw: "")]),
    RuleCase("golden_files_are_exempt", [LintFile("a.golden", "same"), LintFile("b.golden", "same")]),
    RuleCase(
      "a_file_that_ends_like_golden_is_not",
      [LintFile("a.goldens", "same"), LintFile("b.goldens", "same")],
      ["b.goldens: identical to a.goldens"]),
    RuleCase(
      "a_symbolic_link_is_exempt",
      [LintFile("a.txt", "same"), LintFile(path: "b.txt", text: "same\n", isSymbolicLink: true)]),
    RuleCase(
      "groups_come_in_the_order_of_their_digests",
      [
        LintFile("a1.txt", "alpha"), LintFile("a2.txt", "alpha"), LintFile("b1.txt", "zeta"),
        LintFile("b2.txt", "zeta"),
      ],
      ["b2.txt: identical to b1.txt", "a2.txt: identical to a1.txt"]),
    RuleCase(
      "paths_are_in_byte_order_not_locale_order",
      [LintFile("a.txt", "same"), LintFile("B.txt", "same")],
      ["a.txt: identical to B.txt"]),
    RuleCase(
      "paths_with_spaces_are_named_whole",
      [LintFile("a b.txt", "same"), LintFile("c d.txt", "same")],
      ["c d.txt: identical to a b.txt"]),
  ]

  @Test(arguments: cases) func reportsTheCopies(_ testCase: RuleCase) {
    #expect(rendered(Rules.duplicates(testCase.files)) == testCase.expected)
  }
}
