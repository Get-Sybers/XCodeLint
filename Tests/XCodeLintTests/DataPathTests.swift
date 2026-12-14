import Testing

@testable import XCodeLint

struct DataPathTests {
  struct Document: Sendable, CustomTestStringConvertible {
    let name: String
    let text: String
    let values: [JSONStrings.Value]?

    init(_ name: String, _ text: String, _ values: [JSONStrings.Value]?) {
      self.name = name
      self.text = text
      self.values = values
    }

    var testDescription: String { name }
  }

  static func value(_ line: Int, _ key: String, _ text: String) -> JSONStrings.Value {
    JSONStrings.Value(line: line, key: key, text: text)
  }

  static let documents: [Document] = [
    Document("a_string", #"{ "sources": "a.swift" }"#, [value(1, "sources", "a.swift")]),
    Document(
      "an_array_of_strings", "{\n  \"sources\": [\n    \"a.swift\", \"b.swift\",\n    \"c.swift\"\n  ]\n}",
      [value(3, "sources", "a.swift"), value(3, "sources", "b.swift"), value(4, "sources", "c.swift")]),
    Document(
      "a_key_at_any_depth", #"{ "a": [{ "b": { "sources": ["x.swift"] } }] }"#, [value(1, "sources", "x.swift")]),
    Document("another_key", #"{ "names": ["x.swift"], "source": "y.swift" }"#, []),
    Document("a_key_as_a_value", #"{ "a": "sources", "b": ["sources"] }"#, []),
    Document(
      "the_strings_of_an_array_alone",
      #"{ "sources": ["a.swift", 1, null, ["b.swift"], { "c": "d.swift" }, "e.swift"] }"#,
      [value(1, "sources", "a.swift"), value(1, "sources", "e.swift")]),
    Document("a_number_or_an_object", #"{ "sources": 1, "x": "a", "files": { "y": "b" } }"#, []),
    Document("an_empty_object_as_the_value", #"[{ "sources": {} }, "x.swift"]"#, []),
    Document(
      "escapes_are_read", #"{ "sources": ["a\/b.swift", "é.swift", "q\"uote.swift"] }"#,
      [value(1, "sources", "a/b.swift"), value(1, "sources", "\u{E9}.swift"), value(1, "sources", "q\"uote.swift")]),
    Document("an_escaped_key", #"{ "sources": "a.swift" }"#, [value(1, "sources", "a.swift")]),
    Document(
      "two_keys", #"{ "sources": "a.swift", "files": ["b.swift"] }"#,
      [value(1, "sources", "a.swift"), value(1, "files", "b.swift")]),
    Document("not_json", "{ \"sources\": [", nil),
    Document("an_empty_file", "", nil),
  ]

  @Test(arguments: documents) func readsTheStringsUnderTheKeys(_ document: Document) {
    #expect(JSONStrings.values(of: ["sources", "files"], in: Array(document.text.utf8)) == document.values)
  }

  static let entry = Settings.DataPaths(files: "Data/", keys: ["sources"], root: "Sources")

  static func hit(_ path: String, _ line: Int, _ value: String) -> String {
    "\(path):\(line): sources names \(value), which is not there"
  }

  struct Entries: Sendable, CustomTestStringConvertible {
    let name: String
    let entries: [Settings.DataPaths]
    let files: [LintFile]
    let expected: [String]

    init(_ name: String, _ entries: [Settings.DataPaths], _ files: [LintFile], _ expected: [String] = []) {
      self.name = name
      self.entries = entries
      self.files = files
      self.expected = expected
    }

    var testDescription: String { name }
  }

  static let thing = LintFile("Sources/Kit/Thing.swift", "struct Thing {}")

  static let cases: [Entries] = [
    Entries("a_path_that_is_there", [entry], [LintFile("Data/a.json", #"{ "sources": ["Kit/Thing.swift"] }"#), thing]),
    Entries(
      "a_path_that_is_not", [entry],
      [LintFile("Data/a.json", "{", #"  "sources": ["Kit/Thing.swift", "Sources/Kit/Thing.swift"]"#, "}"), thing],
      [hit("Data/a.json", 2, "Sources/Kit/Thing.swift")]),
    Entries("a_folder", [entry], [LintFile("Data/a.json", #"{ "sources": "Kit/" }"#), thing]),
    Entries(
      "from_the_root_without_one", [Settings.DataPaths(files: "Data/a.json", keys: ["sources"])],
      [LintFile("Data/a.json", #"{ "sources": ["Sources/Kit/Thing.swift", "Kit/Thing.swift"] }"#), thing],
      [hit("Data/a.json", 1, "Kit/Thing.swift")]),
    Entries(
      "from_the_root_with_a_slash", [entry],
      [LintFile("Data/a.json", #"{ "sources": "/Sources/Kit/Thing.swift" }"#), thing]),
    Entries("an_empty_string", [entry], [LintFile("Data/a.json", #"{ "sources": "" }"#)]),
    Entries(
      "out_of_the_repository", [entry], [LintFile("Data/a.json", #"{ "sources": "../../a.swift" }"#)],
      ["Data/a.json:1: sources names ../../a.swift, which is outside the repository"]),
    Entries(
      "each_file_the_pattern_matches", [Settings.DataPaths(files: "Data/*/round.json", keys: ["sources"])],
      [
        LintFile("Data/One/round.json", #"{ "sources": "Gone/a.swift" }"#),
        LintFile("Data/Two/round.json", #"{ "sources": "Gone/b.swift" }"#),
        LintFile("Data/Two/other.json", #"{ "sources": "Gone/c.swift" }"#),
      ],
      [hit("Data/One/round.json", 1, "Gone/a.swift"), hit("Data/Two/round.json", 1, "Gone/b.swift")]),
    Entries(
      "a_file_that_is_not_json", [entry],
      [LintFile("Data/a.json", "{ sources: [] }"), LintFile("Data/notes.txt", "sources: Gone/a.swift")],
      ["Data/a.json: not well-formed JSON, so its data paths are not read"]),
    Entries(
      "a_pattern_that_matches_no_file", [Settings.DataPaths(files: "Gone/*/round.json", keys: ["sources"])],
      [LintFile("Data/a.json", "{}")], ["Gone/*/round.json: no file matches these data paths"]),
    Entries(
      "entries_come_in_the_order_of_the_settings",
      [Settings.DataPaths(files: "Data/b.json", keys: ["x"]), Settings.DataPaths(files: "Data/a.json", keys: ["x"])],
      [LintFile("Data/a.json", #"{ "x": "a.swift" }"#), LintFile("Data/b.json", #"{ "x": "b.swift" }"#)],
      [
        "Data/b.json:1: x names b.swift, which is not there", "Data/a.json:1: x names a.swift, which is not there",
      ]),
    Entries("no_entries", [], [LintFile("Data/a.json", #"{ "sources": "Gone/a.swift" }"#)]),
  ]

  @Test(arguments: cases) func findsPathsThatAreNotThere(_ testCase: Entries) {
    let repository = RepositoryPaths(testCase.files.map(\.path))
    #expect(rendered(Rules.dataPaths(testCase.files, testCase.entries, repository: repository)) == testCase.expected)
  }
}
