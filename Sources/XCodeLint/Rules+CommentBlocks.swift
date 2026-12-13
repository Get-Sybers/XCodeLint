extension Rules {
  static func commentBlocks(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) {
      guard let style = CommentStyle(path: file.path) else { continue }
      var run = 0
      for (index, line) in Text.lines(file.bytes).enumerated() {
        switch style.classify(line) {
        case .directive:
          continue
        case .comment:
          run += 1
          if run == 4 {
            findings.append(Finding(path: file.path, line: index + 1, message: "comment block longer than three lines"))
          }
        case .code:
          run = 0
        }
      }
    }
    return findings
  }
}
