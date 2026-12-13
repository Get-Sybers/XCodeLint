import Testing

@testable import XCodeLint

struct ChangelogTests {
  static let missing = "CHANGELOG.md: no ## [Unreleased] section"

  static let cases: [RuleCase] = [
    RuleCase(
      "the_section_is_there", [LintFile("CHANGELOG.md", "# Changelog", "", "## [Unreleased]", "", "## [1.0.0]")]),
    RuleCase("the_section_is_last", [LintFile("CHANGELOG.md", "## [1.0.0]", "## [Unreleased]")]),
    RuleCase("the_heading_may_run_on", [LintFile("CHANGELOG.md", "## [Unreleased] - soon")]),
    RuleCase("no_changelog_means_no_check", []),
    RuleCase("a_changelog_without_the_section", [LintFile("CHANGELOG.md", "# Changelog", "## [1.0.0]")], [missing]),
    RuleCase("an_empty_changelog", [LintFile("CHANGELOG.md", raw: "")], [missing]),
    RuleCase("a_deeper_heading", [LintFile("CHANGELOG.md", "### [Unreleased]")], [missing]),
    RuleCase("an_indented_heading", [LintFile("CHANGELOG.md", " ## [Unreleased]")], [missing]),
    RuleCase("the_word_in_lower_case", [LintFile("CHANGELOG.md", "## [unreleased]")], [missing]),
    RuleCase("the_word_without_brackets", [LintFile("CHANGELOG.md", "## Unreleased")], [missing]),
    RuleCase("the_heading_in_the_middle_of_a_line", [LintFile("CHANGELOG.md", "See ## [Unreleased]")], [missing]),
    RuleCase("another_file_named_like_it", [LintFile("docs/CHANGELOG.md", "## [Unreleased]")]),
  ]

  @Test(arguments: cases) func checksTheSection(_ testCase: RuleCase) {
    #expect(rendered(Rules.changelog(testCase.files)) == testCase.expected)
  }
}
