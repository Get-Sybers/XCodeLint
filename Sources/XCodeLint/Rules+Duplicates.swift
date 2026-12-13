import CryptoKit

extension Rules {
  // Groups come in the order of their SHA-256 digests, so the order depends on the content alone.
  static func duplicates(_ files: [LintFile]) -> [Finding] {
    var groups: [[UInt8]: [LintFile]] = [:]
    for file in byPath(files) where !file.isSymbolicLink && !file.bytes.isEmpty && !file.path.hasSuffix(".golden") {
      groups[Array(SHA256.hash(data: file.bytes)), default: []].append(file)
    }
    var findings: [Finding] = []
    for digest in groups.keys.sorted(by: { $0.lexicographicallyPrecedes($1) }) {
      guard let members = groups[digest] else { continue }
      for file in members.dropFirst() {
        findings.append(Finding(path: file.path, message: "identical to \(members[0].path)"))
      }
    }
    return findings
  }
}
