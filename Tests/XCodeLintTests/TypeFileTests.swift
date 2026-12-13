import Testing

@testable import XCodeLint

struct TypeFileTests {
  static let second = "a second top-level type; one type a file"
  static let misnamed = "the file is not named for its type"
  static let foreign = "an extension of another type; it lives in Type+Concern.swift"
  static let extensions = "a file of extensions is named Type+Concern.swift"

  static let cases: [RuleCase] = [
    RuleCase("one_type_named_for_its_file", [LintFile("Sources/A/Thing.swift", "struct Thing {", "}")]),
    RuleCase(
      "a_type_with_modifiers",
      [LintFile("Sources/A/Thing.swift", "@MainActor", "package final class Thing: Sendable {", "}")]),
    RuleCase(
      "a_generic_type", [LintFile("Sources/A/Box.swift", "struct Box<Value>: Sendable {", "  let value: Value", "}")]),
    RuleCase(
      "nested_and_private_types_beside_it",
      [
        LintFile(
          "Sources/A/Thing.swift", "struct Thing {", "  struct Part {}", "}", "", "private struct Helper {}",
          "fileprivate enum Other {}")
      ]),
    RuleCase(
      "its_own_extension_beside_it",
      [LintFile("Sources/A/Thing.swift", "enum Thing {}", "", "extension Thing.Part: Sendable {}")]),
    RuleCase(
      "two_types",
      [LintFile("Sources/A/Thing.swift", "struct Thing {}", "", "enum Other {}")],
      ["Sources/A/Thing.swift:3: \(second)"]),
    RuleCase(
      "a_type_under_another_name", [LintFile("Sources/A/Things.swift", "struct Thing {}")],
      ["Sources/A/Things.swift:1: \(misnamed)"]),
    RuleCase(
      "an_extension_of_another_type_beside_a_type",
      [LintFile("Sources/A/Thing.swift", "struct Thing {}", "", "extension String {}")],
      ["Sources/A/Thing.swift:3: \(foreign)"]),
    RuleCase(
      "a_file_of_extensions", [LintFile("Sources/A/Thing+Parts.swift", "extension Thing {}", "extension Thing.Part {}")]
    ),
    RuleCase(
      "extensions_under_a_plain_name", [LintFile("Sources/A/Parts.swift", "extension Thing {}")],
      ["Sources/A/Parts.swift:1: \(extensions)"]),
    RuleCase(
      "extensions_with_no_concern", [LintFile("Sources/A/Thing+.swift", "extension Thing {}")],
      ["Sources/A/Thing+.swift:1: \(extensions)"]),
    RuleCase(
      "extensions_of_two_types",
      [LintFile("Sources/A/Thing+Parts.swift", "extension Thing {}", "extension String {}")],
      ["Sources/A/Thing+Parts.swift:1: \(extensions)"]),
    RuleCase("functions_alone", [LintFile("Sources/A/Helpers.swift", "func help() {}", "let limit = 3")]),
    RuleCase("a_test_file", [LintFile("Tests/ATests/Many.swift", "struct One {}", "struct Two {}")]),
    RuleCase(
      "two_types_in_a_package_under_Packages",
      [LintFile("Packages/Model/Sources/Model/Thing.swift", "struct Thing {}", "", "enum Other {}")],
      ["Packages/Model/Sources/Model/Thing.swift:3: \(second)"]),
    RuleCase(
      "a_test_file_of_a_package_under_Packages",
      [LintFile("Packages/Model/Tests/ModelTests/Many.swift", "struct One {}", "struct Two {}")]),
    RuleCase("a_file_that_is_not_swift", [LintFile("Sources/A/notes.txt", "struct One {}", "struct Two {}")]),
  ]

  @Test(arguments: cases) func findsFilesThatAreNotNamedForOneType(_ testCase: RuleCase) {
    #expect(rendered(Rules.typeFiles(testCase.files, sources: Settings.sample.sources)) == testCase.expected)
  }
}
