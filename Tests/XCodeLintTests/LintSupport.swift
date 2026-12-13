import Foundation
import Testing

@testable import XCodeLint

// The marker words are built from parts so that this file does not match itself.
enum Word {
  static let todo = "TO" + "DO"
  static let fixme = "FIX" + "ME"
  static let xxx = "X" + "XX"
  static let hack = "HA" + "CK"
}

struct RuleCase: Sendable, CustomTestStringConvertible {
  let name: String
  let files: [LintFile]
  let expected: [String]

  init(_ name: String, _ files: [LintFile], _ expected: [String] = []) {
    self.name = name
    self.files = files
    self.expected = expected
  }

  var testDescription: String { name }
}

extension LintFile {
  init(_ path: String, _ lines: String...) {
    self.init(path: path, text: lines.map { $0 + "\n" }.joined())
  }

  init(_ path: String, lines: [String]) {
    self.init(path: path, text: lines.map { $0 + "\n" }.joined())
  }

  init(_ path: String, raw text: String) {
    self.init(path: path, text: text)
  }
}

func rendered(_ findings: [Finding]) -> [String] {
  findings.map(\.description)
}

extension Settings {
  // The settings of a repository that keeps its guide, its docs folder and a few zones as they are.
  static let sample = Settings(
    required: ["LICENSE", "README.md", "CHANGELOG.md", "AGENTS.md", ".gitignore", "Package.resolved"],
    licence: Licence(file: "LICENSE", name: "MIT", declaredIn: "README.md"),
    skip: [
      "archive/", "design/", "epoch/", "samples/", "Kept.app/", "docs/Research/", "docs/Signalling/",
      "docs/Resources/", "docs/tuning-plan.md",
    ],
    docs: ["README.md", "AGENTS.md", "docs/"],
    sources: ["Sources/", "Packages/*/Sources/"])

  static let sampleJSON = """
    {
      "required": ["LICENSE", "README.md", "CHANGELOG.md", "AGENTS.md", ".gitignore", "Package.resolved"],
      "licence": { "file": "LICENSE", "name": "MIT", "declared-in": "README.md" },
      "docs": ["README.md", "AGENTS.md", "docs/"]
    }

    """
}

enum Fixture {
  struct Missing: Error {}

  static func directory() throws -> URL {
    guard let base = Bundle.module.resourceURL else { throw Missing() }
    return base.appending(path: "testdata", directoryHint: .isDirectory)
  }

  static func tree() throws -> URL {
    try directory().appending(path: "tree", directoryHint: .isDirectory)
  }

  static func settings() throws -> Settings {
    try Settings.load(root: tree())
  }

  static func expected() throws -> Data {
    try Data(contentsOf: directory().appending(path: "expected.txt", directoryHint: .notDirectory))
  }

  static func paths(under root: URL) throws -> [String] {
    try FileManager.default.subpathsOfDirectory(atPath: root.path(percentEncoded: false))
  }
}

enum TemporaryDirectory {
  static func make() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(
      path: "XCodeLint-tests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }

  static func remove(_ url: URL) {
    try? FileManager.default.removeItem(at: url)
  }
}
