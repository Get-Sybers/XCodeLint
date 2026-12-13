import Foundation

enum LintCommand {
  struct Outcome: Sendable, Equatable {
    let status: Int32
    let output: String
    let errors: String
  }

  static let usage = "usage: XCodeLint [repository-root]"

  // Exit 0 for a clean tree, 1 for findings and 2 when the lint could not run.
  static func run(
    arguments: [String], currentDirectory: String, environment: [String: String]? = nil
  ) -> Outcome {
    guard arguments.count <= 1 else {
      return Outcome(status: 2, output: "", errors: usage + "\n")
    }
    if arguments.first == "-h" || arguments.first == "--help" {
      return Outcome(status: 0, output: usage + "\n", errors: "")
    }
    let argument = arguments.first ?? "."
    let root = URL(
      filePath: argument.hasPrefix("/") ? argument : currentDirectory + "/" + argument,
      directoryHint: .isDirectory
    ).standardizedFileURL
    guard (try? root.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
      return Outcome(status: 2, output: "", errors: "XCodeLint: \(argument): not a directory\n")
    }
    do {
      let settings = try Settings.load(root: root)
      let paths = RepositoryFiles.select(try GitFiles.paths(in: root, environment: environment), skip: settings.skip)
      let findings = Rules.check(try RepositoryFiles.load(root: root, paths: paths), settings)
      return Outcome(status: findings.isEmpty ? 0 : 1, output: Report.render(findings), errors: "")
    } catch {
      return Outcome(status: 2, output: "", errors: "XCodeLint: \(error)\n")
    }
  }
}
