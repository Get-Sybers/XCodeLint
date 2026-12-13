import Testing

@testable import XCodeLint

struct LicenceTests {
  static let declared = LintFile("README.md", "# Title", "", "Licence: MIT. The text is in LICENSE.")
  static let mit = Settings.Licence(file: "LICENSE", name: "MIT", declaredIn: "README.md")
  static let notMIT = "LICENSE: not the MIT licence that README.md declares"
  static let noDeclaration = "README.md: no 'Licence: MIT' line"

  static let cases: [RuleCase] = [
    RuleCase("both_agree", [LintFile("LICENSE", "MIT License", "", "Copyright"), declared]),
    RuleCase("a_licence_without_a_final_newline", [LintFile("LICENSE", raw: "MIT License"), declared]),
    RuleCase("no_licence_file_means_no_check", [LintFile("README.md", "# Title")]),
    RuleCase("no_files_at_all", []),
    RuleCase("the_first_line_names_another_licence", [LintFile("LICENSE", "Apache License"), declared], [notMIT]),
    RuleCase("the_first_line_is_longer", [LintFile("LICENSE", "The MIT License"), declared], [notMIT]),
    RuleCase("the_first_line_is_not_the_title", [LintFile("LICENSE", "", "MIT License"), declared], [notMIT]),
    RuleCase("an_empty_licence", [LintFile("LICENSE", raw: ""), declared], [notMIT]),
    RuleCase(
      "a_title_that_ends_in_a_carriage_return", [LintFile("LICENSE", raw: "MIT License\r\nText\r\n"), declared],
      [notMIT]),
    RuleCase(
      "the_title_is_case_sensitive", [LintFile("LICENSE", "Mit License"), declared], [notMIT]),
    RuleCase(
      "the_readme_has_no_declaration",
      [LintFile("LICENSE", "MIT License"), LintFile("README.md", "# Title", "Some text.")], [noDeclaration]),
    RuleCase("the_readme_is_missing", [LintFile("LICENSE", "MIT License")], [noDeclaration]),
    RuleCase(
      "the_declaration_is_indented",
      [LintFile("LICENSE", "MIT License"), LintFile("README.md", " Licence: MIT")], [noDeclaration]),
    RuleCase(
      "the_declaration_spells_licence_the_american_way",
      [LintFile("LICENSE", "MIT License"), LintFile("README.md", "License: MIT")], [noDeclaration]),
    RuleCase(
      "the_declaration_names_another_licence",
      [LintFile("LICENSE", "MIT License"), LintFile("README.md", "Licence: Apache-2.0")], [noDeclaration]),
    RuleCase(
      "the_declaration_may_run_on",
      [LintFile("LICENSE", "MIT License"), LintFile("README.md", "Licence: MIT-0")]),
    RuleCase(
      "both_are_wrong_and_the_licence_comes_first",
      [LintFile("LICENSE", "Other"), LintFile("README.md", "Nothing")], [notMIT, noDeclaration]),
  ]

  @Test(arguments: cases) func checksTheLicence(_ testCase: RuleCase) {
    #expect(rendered(Rules.licence(testCase.files, licence: Self.mit)) == testCase.expected)
  }

  @Test func noLicenceInTheSettingsMeansNoCheck() {
    #expect(Rules.licence([LintFile("LICENSE", "Other"), LintFile("README.md", "x")], licence: nil).isEmpty)
  }

  @Test func theSettingsNameTheFilesAndTheLicence() {
    let apache = Settings.Licence(file: "LICENSE.txt", name: "Apache", declaredIn: "docs/About.md")
    let agree = [LintFile("LICENSE.txt", "Apache License"), LintFile("docs/About.md", "Licence: Apache-2.0")]
    #expect(Rules.licence(agree, licence: apache).isEmpty)
    let disagree = [LintFile("LICENSE.txt", "MIT License"), LintFile("README.md", "Licence: Apache")]
    #expect(
      rendered(Rules.licence(disagree, licence: apache)) == [
        "LICENSE.txt: not the Apache licence that docs/About.md declares",
        "docs/About.md: no 'Licence: Apache' line",
      ])
  }
}
