import Foundation

@main
enum XCodeLint {
  static func main() {
    let outcome = LintCommand.run(
      arguments: Array(CommandLine.arguments.dropFirst()),
      currentDirectory: FileManager.default.currentDirectoryPath
    )
    FileHandle.standardOutput.write(Data(outcome.output.utf8))
    FileHandle.standardError.write(Data(outcome.errors.utf8))
    exit(outcome.status)
  }
}
