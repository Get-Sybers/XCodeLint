import Testing

@testable import XCodeLint

struct RequiredFilesTests {
  static let required = [
    "LICENSE", "README.md", "CHANGELOG.md", "AGENTS.md", ".gitignore", "Package.resolved",
  ]

  static func files(without missing: String...) -> [LintFile] {
    required.filter { !missing.contains($0) }.map { LintFile($0, "x") }
  }

  static let cases: [RuleCase] = [
    RuleCase("every_file_is_there", files()),
    RuleCase("nothing_is_there", [], required.map { "\($0): missing" }),
    RuleCase("the_licence_is_missing", files(without: "LICENSE"), ["LICENSE: missing"]),
    RuleCase("the_readme_is_missing", files(without: "README.md"), ["README.md: missing"]),
    RuleCase("the_changelog_is_missing", files(without: "CHANGELOG.md"), ["CHANGELOG.md: missing"]),
    RuleCase("the_guide_is_missing", files(without: "AGENTS.md"), ["AGENTS.md: missing"]),
    RuleCase("the_ignore_file_is_missing", files(without: ".gitignore"), [".gitignore: missing"]),
    RuleCase(
      "two_missing_files_come_in_the_order_of_the_list",
      files(without: ".gitignore", "README.md"), ["README.md: missing", ".gitignore: missing"]),
    RuleCase(
      "a_file_in_a_folder_is_not_the_file_at_the_root",
      files(without: "README.md") + [LintFile("docs/README.md", "x")], ["README.md: missing"]),
    RuleCase(
      "a_file_with_another_case_is_another_file",
      files(without: "LICENSE") + [LintFile("License", "x")], ["LICENSE: missing"]),
  ]

  @Test(arguments: cases) func reportsTheMissingFiles(_ testCase: RuleCase) {
    #expect(rendered(Rules.requiredFiles(testCase.files, required: Self.required)) == testCase.expected)
  }

  @Test func nothingIsRequiredByDefault() {
    #expect(Rules.requiredFiles([], required: Settings().required).isEmpty)
  }
}
