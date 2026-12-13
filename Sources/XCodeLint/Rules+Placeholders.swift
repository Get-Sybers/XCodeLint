extension Rules {
  private static let templateSuffixes = [
    ".h", ".m", ".mm", ".c", ".cc", ".cpp", ".modulemap", ".xcconfig", ".plist", ".strings", ".metal",
    ".entitlements", ".pch",
  ]
  private static let opening: [UInt8] = [0x3C, 0x23]
  private static let closing: [UInt8] = [0x23, 0x3E]

  // A template's placeholder, a name between the two marks Xcode draws as a token, that nobody filled in.
  static func placeholders(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files)
    where FileKind.isCode(file.path) || templateSuffixes.contains(where: { file.path.hasSuffix($0) }) {
      for (index, line) in Text.lines(file.bytes).enumerated() where hasPlaceholder(line) {
        findings.append(Finding(path: file.path, line: index + 1, message: "an Xcode placeholder is left in the file"))
      }
    }
    return findings
  }

  private static func hasPlaceholder(_ line: [UInt8]) -> Bool {
    var index = 0
    while index + 1 < line.count {
      if Text.matches(opening, in: line, at: index) {
        var end = index + 2
        while end + 1 < line.count {
          if Text.matches(closing, in: line, at: end) {
            return end > index + 2
          }
          end += 1
        }
        return false
      }
      index += 1
    }
    return false
  }
}
