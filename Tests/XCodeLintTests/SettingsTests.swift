import Foundation
import Testing

@testable import XCodeLint

struct SettingsTests {
  @Test func theDefaultsLintAPlainPackage() {
    #expect(Settings() == Settings(required: [], licence: nil, skip: [], docs: ["README.md"], sources: ["Sources/"]))
  }

  @Test func anEmptyFileKeepsTheDefaults() throws {
    #expect(try Settings.decode(Data("{}".utf8)) == Settings())
  }

  @Test func everyKeyIsRead() throws {
    let settings = try Settings.decode(Data(Settings.sampleJSON.utf8))
    #expect(settings.required == Settings.sample.required)
    #expect(settings.licence == Settings.sample.licence)
    #expect(settings.docs == Settings.sample.docs)
    #expect(settings.skip.isEmpty)
    #expect(settings.sources == ["Sources/"])
  }

  @Test func thePathRulesReadEveryMarkdownFileAndNoDataByDefault() {
    #expect(Settings().codeSpans == nil)
    #expect(Settings().pathRoots.isEmpty)
    #expect(Settings().dataPaths.isEmpty)
  }

  @Test func thePathKeysAreRead() throws {
    let settings = try Settings.decode(
      Data(
        """
        {
          "code-spans": ["README.md", "docs/"],
          "path-roots": ["App/Modules", "App/Modules/*"],
          "data-paths": [
            { "files": "App/Modules/*/Resources/round-data.json", "keys": ["sources"], "root": "App/Modules" },
            { "files": "data.json", "keys": ["files", "paths"] }
          ]
        }
        """.utf8))
    #expect(settings.codeSpans == ["README.md", "docs/"])
    #expect(settings.pathRoots == ["App/Modules", "App/Modules/*"])
    #expect(
      settings.dataPaths == [
        Settings.DataPaths(files: "App/Modules/*/Resources/round-data.json", keys: ["sources"], root: "App/Modules"),
        Settings.DataPaths(files: "data.json", keys: ["files", "paths"]),
      ])
  }

  @Test func anUnknownKeyOfDataPathsIsRefused() {
    #expect(throws: Settings.Invalid(description: ".xcodelint.json: unknown key 'roots'")) {
      try Settings.decode(Data(#"{ "data-paths": [{ "files": "a.json", "keys": [], "roots": "" }] }"#.utf8))
    }
  }

  @Test(arguments: [
    #"{ "data-paths": [{ "keys": ["sources"] }] }"#, #"{ "data-paths": [{ "files": "a.json" }] }"#,
    #"{ "data-paths": { "files": "a.json", "keys": [] } }"#, #"{ "code-spans": "README.md" }"#,
    #"{ "path-roots": "Sources" }"#,
  ])
  func pathKeysOfTheWrongShapeAreRefused(_ text: String) {
    #expect(throws: Settings.Invalid.self) {
      try Settings.decode(Data(text.utf8))
    }
  }

  @Test func anUnknownKeyIsRefused() {
    #expect(throws: Settings.Invalid(description: ".xcodelint.json: unknown key 'skips'")) {
      try Settings.decode(Data(#"{ "skip": [], "skips": [] }"#.utf8))
    }
  }

  struct Match: Sendable, CustomTestStringConvertible {
    let pattern: String
    let path: String
    let matches: Bool

    init(_ pattern: String, _ path: String, _ matches: Bool) {
      self.pattern = pattern
      self.path = path
      self.matches = matches
    }

    var testDescription: String { "\(pattern) \(path)" }
  }

  static let matches: [Match] = [
    Match("Sources/", "Sources/A/a.swift", true),
    Match("Sources/", "Sources", false),
    Match("Sources/", "Tests/A/a.swift", false),
    Match("docs/plan.md", "docs/plan.md", true),
    Match("Packages/*/Sources/", "Packages/Model/Sources/Model/a.swift", true),
    Match("Packages/*/Sources/", "Packages/Model/Tests/a.swift", false),
    Match("Packages/*/Sources/", "Packages/Model/Sources", false),
    Match("Packages/*/Sources/", "Packages/Sources/a.swift", false),
    Match("*/Resources/", "App/Resources/a.png", true),
    Match("*/Resources/", "Resources/a.png", false),
  ]

  @Test(arguments: matches) func aPatternIsAPrefixWithStars(_ match: Match) {
    #expect(PathPattern.matches(match.pattern, match.path) == match.matches)
  }
}
