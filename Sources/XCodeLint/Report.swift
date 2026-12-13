enum Report {
  // A clean tree prints nothing; otherwise the findings come one to a line, then the count.
  static func render(_ findings: [Finding]) -> String {
    guard !findings.isEmpty else { return "" }
    let lines = findings.map(\.description) + ["XCodeLint: \(findings.count) failure(s)"]
    return lines.joined(separator: "\n") + "\n"
  }
}
