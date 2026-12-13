extension Rules {
  private static let phrases = WordSet([
    "will", "roadmap", "tbd", "wip", "not yet", "coming soon", "planned", "in progress", "future work",
    "to be added", "to be done", "to be decided",
  ])

  private static func hasPlanWording(_ line: [UInt8]) -> Bool {
    phrases.contained(
      in: Text.lowercased(line),
      mayPrecede: { !Text.isAlphanumeric($0) },
      mayFollow: { !Text.isAlphanumeric($0) })
  }

  private static func isTickBox(_ line: [UInt8]) -> Bool {
    let start = Text.skipSpaces(line)
    guard start + 4 < line.count, line[start] == 0x2D || line[start] == 0x2A else { return false }
    let state = line[start + 3]
    return line[start + 1] == 0x20 && line[start + 2] == 0x5B && (state == 0x20 || state == 0x78 || state == 0x58)
      && line[start + 4] == 0x5D
  }

  // A fence line is blank like what it holds; only a fence at column 0 counts.
  static func planWording(_ files: [LintFile], docs: [String]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where FileKind.isDoc(file.path, docs: docs) {
      var fenced = false
      for (index, line) in Text.lines(file.bytes).enumerated() {
        if Text.matches(Self.fence, in: line, at: 0) {
          fenced.toggle()
          continue
        }
        if fenced {
          continue
        }
        let plain = Text.strippingCodeSpans(line)
        if hasPlanWording(plain) || isTickBox(plain) {
          findings.append(Finding(path: file.path, line: index + 1, message: "plan or status wording; docs state fact"))
        }
      }
    }
    return findings
  }

  private static let fence: [UInt8] = [0x60, 0x60, 0x60]
}
