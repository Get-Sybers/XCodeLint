import Testing

@testable import XCodeLint

struct StructureTests {
  static let sibling = "sibling path dependency in a committed manifest"
  static let getter = "get-prefixed function; name the verb of the work"

  static let manifests: [RuleCase] = [
    RuleCase(
      "a_sibling_path", [LintFile("Package.swift", "let p = Package(", "  dependencies: [.package(path: \"../x\")])")],
      ["Package.swift:2: \(sibling)"]),
    RuleCase(
      "a_sibling_path_after_spaces", [LintFile("Package.swift", ".package(path:   \"../x\")")],
      ["Package.swift:1: \(sibling)"]),
    RuleCase(
      "a_manifest_for_a_toolchain", [LintFile("Package@swift-6.0.swift", ".package(path: \"../x\")")],
      ["Package@swift-6.0.swift:1: \(sibling)"]),
    RuleCase("a_path_inside_the_package", [LintFile("Package.swift", ".package(path: \"Vendor/x\")")]),
    RuleCase(
      "a_package_by_url", [LintFile("Package.swift", ".package(url: \"https://example.com/x\", from: \"1.0.0\")")]),
    RuleCase("another_swift_file", [LintFile("Sources/A/Paths.swift", "let x = Thing(path: \"../x\")")]),
  ]

  @Test(arguments: manifests) func findsSiblingPaths(_ testCase: RuleCase) {
    #expect(rendered(Rules.siblingPaths(testCase.files)) == testCase.expected)
  }

  // Built from parts so that this file does not match the rule itself.
  static let function = "fu" + "nc "

  static let names: [RuleCase] = [
    RuleCase(
      "a_get_function", [LintFile("A.swift", function + "getName() -> String { \"\" }")], ["A.swift:1: \(getter)"]),
    RuleCase(
      "an_indented_static_get_function",
      [LintFile("A.swift", "struct A {", "  static " + function + " getCount() -> Int { 0 }", "}")],
      ["A.swift:2: \(getter)"]),
    RuleCase("a_word_that_starts_with_get", [LintFile("A.swift", "func getter() {}", "func gets() {}")]),
    RuleCase("a_function_named_get", [LintFile("A.swift", "func get() {}")]),
    RuleCase("a_call_is_not_a_declaration", [LintFile("A.swift", "let x = store.getValue()")]),
    RuleCase("a_word_that_ends_in_func", [LintFile("A.swift", "let myfunc getValue = 1")]),
    RuleCase("a_file_that_is_not_swift", [LintFile("a.txt", function + "getName() {}")]),
  ]

  @Test(arguments: names) func findsPrefixedNames(_ testCase: RuleCase) {
    #expect(rendered(Rules.prefixedNames(testCase.files)) == testCase.expected)
  }

  static let plist = """
    <?xml version="1.0" encoding="UTF-8"?>
    <plist version="1.0"><dict><key>a</key><string>b</string></dict></plist>
    """

  static let lists: [RuleCase] = [
    RuleCase("a_property_list", [LintFile("Info.plist", raw: plist)]),
    RuleCase("entitlements", [LintFile("App.entitlements", raw: plist)]),
    RuleCase(
      "text_that_is_no_property_list", [LintFile("Info.plist", raw: "<plist><dict>")],
      ["Info.plist: not a well-formed property list"]),
    RuleCase(
      "broken_entitlements", [LintFile("App.entitlements", raw: "{")],
      ["App.entitlements: not a well-formed property list"]),
    RuleCase("another_file", [LintFile("a.json", raw: "{")]),
  ]

  @Test(arguments: lists) func findsBrokenPropertyLists(_ testCase: RuleCase) {
    #expect(rendered(Rules.propertyLists(testCase.files)) == testCase.expected)
  }
}
