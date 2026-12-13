import Testing

@testable import XCodeLint

struct AssetCatalogueTests {
  static let loose = "a file in an asset catalogue outside any asset set"
  static let icon = "an Icon Composer icon inside an asset catalogue"

  static let cases: [RuleCase] = [
    RuleCase(
      "sets_and_their_contents",
      [
        LintFile("App/Assets.xcassets/Contents.json", "{}"),
        LintFile("App/Assets.xcassets/Logo.imageset/Contents.json", "{}"),
        LintFile("App/Assets.xcassets/Logo.imageset/logo.png", "x"),
        LintFile("App/Assets.xcassets/AppIcon.appiconset/icon.png", "x"),
      ]),
    RuleCase(
      "a_group_folder_holds_sets",
      [
        LintFile("Assets.xcassets/Brand/Contents.json", "{}"),
        LintFile("Assets.xcassets/Brand/Accent.colorset/Contents.json", "{}"),
      ]),
    RuleCase(
      "a_picture_at_the_top_of_a_catalogue", [LintFile("App/Assets.xcassets/banner.png", "x")],
      ["App/Assets.xcassets/banner.png: \(loose)"]),
    RuleCase(
      "a_picture_in_a_group_folder", [LintFile("Assets.xcassets/Brand/banner.png", "x")],
      ["Assets.xcassets/Brand/banner.png: \(loose)"]),
    RuleCase(
      "an_icon_inside_a_catalogue_is_found_once",
      [
        LintFile("App/Assets.xcassets/AppIcon.icon/icon.json", "{}"),
        LintFile("App/Assets.xcassets/AppIcon.icon/Assets/a.png", "x"),
      ],
      ["App/Assets.xcassets/AppIcon.icon: \(icon)"]),
    RuleCase("an_icon_beside_a_catalogue", [LintFile("App/AppIcon.icon/icon.json", "{}")]),
    RuleCase("a_picture_outside_any_catalogue", [LintFile("App/banner.png", "x")]),
  ]

  @Test(arguments: cases) func checksTheCatalogues(_ testCase: RuleCase) {
    #expect(rendered(Rules.assetCatalogues(testCase.files)) == testCase.expected)
  }
}
