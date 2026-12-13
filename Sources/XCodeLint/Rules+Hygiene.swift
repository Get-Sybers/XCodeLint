extension Rules {
  private static let unreleased = Array("## [Unreleased]".utf8)

  private static func file(_ path: String, in files: [LintFile]) -> LintFile? {
    files.first { $0.path == path }
  }

  static func requiredFiles(_ files: [LintFile], required: [String]) -> [Finding] {
    let present = Set(files.map(\.path))
    return required.filter { !present.contains($0) }.map { Finding(path: $0, message: "missing") }
  }

  // The licence file opens with its title, and the file that declares it has a line that starts 'Licence: <name>'.
  static func licence(_ files: [LintFile], licence: Settings.Licence?) -> [Finding] {
    guard let licence, let licenceFile = file(licence.file, in: files) else { return [] }
    let title = Array("\(licence.name) License".utf8)
    let declaration = "Licence: \(licence.name)"
    var findings: [Finding] = []
    if Text.lines(licenceFile.bytes).first != title {
      findings.append(
        Finding(path: licence.file, message: "not the \(licence.name) licence that \(licence.declaredIn) declares"))
    }
    let declared = file(licence.declaredIn, in: files).map { declaring in
      Text.lines(declaring.bytes).contains { Text.matches(Array(declaration.utf8), in: $0, at: 0) }
    }
    if declared != true {
      findings.append(Finding(path: licence.declaredIn, message: "no '\(declaration)' line"))
    }
    return findings
  }

  static func changelog(_ files: [LintFile]) -> [Finding] {
    guard let changelogFile = file("CHANGELOG.md", in: files) else { return [] }
    if Text.lines(changelogFile.bytes).contains(where: { Text.matches(unreleased, in: $0, at: 0) }) {
      return []
    }
    return [Finding(path: "CHANGELOG.md", message: "no ## [Unreleased] section")]
  }
}
