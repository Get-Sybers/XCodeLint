extension Rules {
  // The words are split so this file does not match itself.
  private static let markers = WordSet(["TO" + "DO", "FIX" + "ME", "X" + "XX", "HA" + "CK"])

  private static func hasMarker(_ line: [UInt8]) -> Bool {
    markers.contained(
      in: Text.strippingCodeSpans(line),
      mayPrecede: { !(Text.isAlphanumeric($0) || $0 == 0x5F || $0 == 0x2E) },
      mayFollow: { !(Text.isAlphanumeric($0) || $0 == 0x5F || $0 == 0x28) })
  }

  // Code files come first, then the docs, each in path order.
  static func trackingMarkers(_ files: [LintFile], docs: [String]) -> [Finding] {
    let sorted = byPath(files)
    var findings: [Finding] = []
    let kept = sorted.filter { FileKind.isCode($0.path) } + sorted.filter { FileKind.isDoc($0.path, docs: docs) }
    for file in kept {
      for (index, line) in Text.lines(file.bytes).enumerated() where hasMarker(line) {
        findings.append(
          Finding(path: file.path, line: index + 1, message: "tracking marker; record changes in CHANGELOG.md"))
      }
    }
    return findings
  }
}
