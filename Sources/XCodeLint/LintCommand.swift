import Foundation

enum LintCommand {
  struct Outcome: Sendable, Equatable {
    let status: Int32
    let output: String
    let errors: String
  }

  static let usage = "usage: XCodeLint [--settings <file>] [repository-root]"

  // Exit 0 for a clean tree, 1 for findings and 2 when the lint could not run.
  static func run(
    arguments: [String], currentDirectory: String, environment: [String: String]? = nil
  ) -> Outcome {
    if arguments == ["-h"] || arguments == ["--help"] {
      return Outcome(status: 0, output: usage + "\n", errors: "")
    }
    var rest = arguments[...]
    var settingsFile: String?
    if rest.first == "--settings" {
      guard rest.count >= 2 else {
        return Outcome(status: 2, output: "", errors: usage + "\n")
      }
      settingsFile = rest[rest.startIndex + 1]
      rest = rest.dropFirst(2)
    }
    guard rest.count <= 1 else {
      return Outcome(status: 2, output: "", errors: usage + "\n")
    }
    let argument = rest.first ?? "."
    let root = URL(
      filePath: argument.hasPrefix("/") ? argument : currentDirectory + "/" + argument,
      directoryHint: .isDirectory
    ).standardizedFileURL
    guard (try? root.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
      return Outcome(status: 2, output: "", errors: "XCodeLint: \(argument): not a directory\n")
    }
    do {
      let settings = try Settings.load(root: root, file: settingsFile)
      let listed = try GitFiles.paths(in: root, environment: environment)
      let files = try RepositoryFiles.load(root: root, paths: RepositoryFiles.select(listed, skip: settings.skip))
      var findings = Rules.check(files, settings, repository: RepositoryPaths.scan(root: root, paths: listed))
      var notes: [String] = []
      if files.contains(where: { ProjectCheck.isProjectFile($0.path) }) {
        let xcode = settings.xcodebuild ? Xcodebuild.find(root: root, environment: environment) : nil
        if settings.xcodebuild && xcode == nil {
          notes.append("xcodebuild was not found; the checks that ask Xcode were left out")
        }
        let project = ProjectCheck(root: root, files: files, xcode: xcode).run()
        findings += project.findings
        notes += project.notes
      }
      let errors = notes.map { "XCodeLint: \($0)\n" }.joined()
      return Outcome(status: findings.isEmpty ? 0 : 1, output: Report.render(findings), errors: errors)
    } catch {
      return Outcome(status: 2, output: "", errors: "XCodeLint: \(error)\n")
    }
  }
}
