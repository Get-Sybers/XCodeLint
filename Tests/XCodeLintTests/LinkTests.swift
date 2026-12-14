import Testing

@testable import XCodeLint

struct LinkTests {
  static func hit(_ path: String, _ line: Int, _ target: String) -> String {
    "\(path):\(line): links to \(target), which is not there"
  }

  static let guide = LintFile("docs/guide.md", "# Guide")
  static let readme = LintFile("README.md", "# Title")

  static func page(_ lines: String...) -> LintFile {
    LintFile("docs/page.md", lines: lines)
  }

  static let destinations: [RuleCase] = [
    RuleCase("a_link_to_a_file_that_is_there", [page("[The guide](guide.md)"), guide]),
    RuleCase("a_broken_link", [page("[A page](gone.md)")], [hit("docs/page.md", 1, "gone.md")]),
    RuleCase("an_image", [page("![A picture](art/gone.png)")], [hit("docs/page.md", 1, "art/gone.png")]),
    RuleCase("a_link_up_a_folder", [page("[Title](../README.md)"), readme]),
    RuleCase(
      "a_link_from_the_root", [page("[Title](/README.md) and [guide](/guide.md)"), readme, guide],
      [hit("docs/page.md", 1, "/guide.md")]),
    RuleCase("a_link_to_a_folder", [page("[Docs](../docs/) and [here](.)"), guide]),
    RuleCase(
      "a_fragment_and_a_query_are_not_the_path",
      [page("[a](guide.md#top) [b](guide.md?plain=1) [c](gone.md#top)"), guide], [hit("docs/page.md", 1, "gone.md#top")]
    ),
    RuleCase("an_anchor_alone", [page("[Top](#top)")]),
    RuleCase(
      "a_scheme_is_no_path",
      [page("[a](https://example.com/gone.md) [b](mailto:a@example.com) [c](doc:Gone) [d](x-slvr:gone)")]),
    RuleCase("a_url_that_opens_with_two_slashes", [page("[a](//example.com/gone.md)")]),
    RuleCase("a_docc_link_and_a_symbol_link", [page("See <doc:Gone> and ``Gone/Symbol``.")]),
    RuleCase(
      "a_percent_escape_names_a_file_with_a_space", [page("[a](two%20words.md)"), LintFile("docs/two words.md", "x")]
    ),
    RuleCase("angle_brackets_hold_a_space", [page("[a](<two words.md>)"), LintFile("docs/two words.md", "x")]),
    RuleCase(
      "a_bad_percent_escape_is_read_as_it_is", [page("[a](100%.md)"), LintFile("docs/100%.md", "x")]),
    RuleCase("a_title_after_the_destination", [page("[a](guide.md \"The guide\")"), guide]),
    RuleCase("parentheses_in_the_destination", [page("[a](a(b).md)"), LintFile("docs/a(b).md", "x")]),
    RuleCase("an_escaped_parenthesis", [page("[a](a\\(b.md)"), LintFile("docs/a(b.md", "x")]),
    RuleCase("an_empty_destination", [page("[a]() and [b](<>)")]),
    RuleCase("an_escaped_bracket_opens_no_link", [page("a \\](gone.md)")]),
    RuleCase(
      "a_link_whose_text_is_code", [page("[`guide`](gone.md)")], [hit("docs/page.md", 1, "gone.md")]),
    RuleCase(
      "the_case_of_a_name_counts", [page("[a](Guide.md)"), guide], [hit("docs/page.md", 1, "Guide.md")]),
    RuleCase(
      "out_of_the_repository", [page("[a](../../a.md)")],
      ["docs/page.md:1: links to ../../a.md, which is outside the repository"]),
  ]

  static let definitions: [RuleCase] = [
    RuleCase(
      "a_reference_definition",
      [page("[guide]: guide.md", "[gone]: gone.md \"Gone\"", "  [far]: <far away.md>"), guide],
      [hit("docs/page.md", 2, "gone.md"), hit("docs/page.md", 3, "far away.md")]),
    RuleCase("a_footnote_is_no_definition", [page("[^1]: gone.md")]),
    RuleCase("a_definition_in_a_code_span", [page("`[gone]: gone.md`")]),
    RuleCase("a_bracket_in_the_middle_of_a_line", [page("text [gone]: gone.md")]),
  ]

  static let attributes: [RuleCase] = [
    RuleCase(
      "the_source_of_an_image_tag",
      [page("<img src=\"gone.png\" alt=\"x\">", "<a href='guide.md'>guide</a>"), guide],
      [hit("docs/page.md", 1, "gone.png")]),
    RuleCase("an_unquoted_value", [page("<img src=gone.png>")], [hit("docs/page.md", 1, "gone.png")]),
    RuleCase("an_attribute_in_capitals", [page("<IMG SRC=\"gone.png\">")], [hit("docs/page.md", 1, "gone.png")]),
    RuleCase("a_tag_over_two_lines", [page("<img", "  src=\"gone.png\">")], [hit("docs/page.md", 2, "gone.png")]),
    RuleCase("an_attribute_outside_a_tag", [page("Set src=\"gone.png\" in the tag.")]),
    RuleCase("an_attribute_that_ends_in_the_name", [page("<img data-src=\"gone.png\">")]),
    RuleCase("a_url_in_an_attribute", [page("<a href=\"https://example.com\">x</a>")]),
  ]

  static let code: [RuleCase] = [
    RuleCase("a_code_span", [page("`[a](gone.md)` and `<img src=\"gone.png\">`")]),
    RuleCase("a_code_span_of_two_backticks", [page("``[a](gone.md) ` x``")]),
    RuleCase(
      "a_code_span_over_two_lines", [page("`a", "[b](gone.md)`", "[c](gone.md)")], [hit("docs/page.md", 3, "gone.md")]),
    RuleCase(
      "a_lone_backtick_hides_nothing", [page("a ` [b](gone.md)")], [hit("docs/page.md", 1, "gone.md")]),
    RuleCase(
      "an_escaped_backtick_opens_no_span", [page("\\`[b](gone.md)`")], [hit("docs/page.md", 1, "gone.md")]),
    RuleCase(
      "a_blank_line_ends_a_span", [page("`a", "", "[b](gone.md)`")], [hit("docs/page.md", 3, "gone.md")]),
    RuleCase("a_fenced_block", [page("```swift", "[a](gone.md)", "```")]),
    RuleCase("a_tilde_fence", [page("~~~", "[a](gone.md)", "~~~")]),
    RuleCase("an_indented_fence_in_a_list", [page("- a", "  ```", "  [a](gone.md)", "  ```")]),
    RuleCase("a_fence_in_a_quote", [page("> ```", "> [a](gone.md)", "> ```")]),
    RuleCase("a_longer_fence_closes_on_its_own_length", [page("````", "```", "[a](gone.md)", "````")]),
    RuleCase(
      "a_fence_of_another_mark_does_not_close", [page("```", "~~~", "[a](gone.md)", "```", "[b](gone.md)")],
      [hit("docs/page.md", 5, "gone.md")]),
    RuleCase(
      "three_backticks_with_one_in_the_info_are_a_span", [page("```a```", "[b](gone.md)")],
      [hit("docs/page.md", 2, "gone.md")]),
    RuleCase("an_open_fence_hides_the_rest", [page("```", "[a](gone.md)")]),
  ]

  static let files: [RuleCase] = [
    RuleCase(
      "a_link_over_two_lines", [page("[The", "page](gone.md)")], [hit("docs/page.md", 2, "gone.md")]),
    RuleCase(
      "links_come_in_the_order_of_the_page",
      [page("<img src=\"a.png\"> [b](b.md)", "[c]: c.md", "[d](d.md)")],
      [
        hit("docs/page.md", 1, "a.png"), hit("docs/page.md", 1, "b.md"), hit("docs/page.md", 2, "c.md"),
        hit("docs/page.md", 3, "d.md"),
      ]),
    RuleCase("a_carriage_return", [LintFile("a.md", raw: "[a](gone.md)\r\n")], [hit("a.md", 1, "gone.md")]),
    RuleCase(
      "any_markdown_file", [LintFile("lib/Notes.markdown", "[a](gone.md)")], [hit("lib/Notes.markdown", 1, "gone.md")]),
    RuleCase("a_text_file_is_not_read", [LintFile("notes.txt", "[a](gone.md)")]),
    RuleCase(
      "files_come_in_byte_order", [LintFile("b.md", "[a](gone.md)"), LintFile("a.md", "[a](gone.md)")],
      [hit("a.md", 1, "gone.md"), hit("b.md", 1, "gone.md")]),
  ]

  @Test(arguments: destinations + definitions + attributes + code + files)
  func findsBrokenLinks(_ testCase: RuleCase) {
    let repository = RepositoryPaths(testCase.files.map(\.path))
    #expect(rendered(Rules.links(testCase.files, repository: repository)) == testCase.expected)
  }

  @Test func aFileOutsideTheFilesReadIsThere() {
    let files = [LintFile("README.md", "[Old](archive/old.md) and [gone](archive/gone.md)")]
    let repository = RepositoryPaths(["README.md", "archive/old.md"])
    #expect(rendered(Rules.links(files, repository: repository)) == [Self.hit("README.md", 1, "archive/gone.md")])
  }

  @Test func aPathInsideASubmoduleIsThere() {
    let files = [LintFile("README.md", "[Vendor](Vendor/Kit/README.md) and [gone](Vendor/Gone/README.md)")]
    let repository = RepositoryPaths(["README.md"], opaque: ["Vendor/Kit"])
    #expect(rendered(Rules.links(files, repository: repository)) == [Self.hit("README.md", 1, "Vendor/Gone/README.md")])
  }
}
