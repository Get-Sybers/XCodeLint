extension Rules {
  // Each value under a key the settings name is a path from the entry's root, and the JSON files it is read from are
  // those its pattern matches; a pattern that matches none is a finding too.
  static func dataPaths(_ files: [LintFile], _ entries: [Settings.DataPaths], repository: RepositoryPaths) -> [Finding]
  {
    let sorted = byPath(files)
    var findings: [Finding] = []
    for entry in entries {
      let matched = sorted.filter { $0.path.hasSuffix(".json") && PathPattern.matches(entry.files, $0.path) }
      if matched.isEmpty {
        findings.append(Finding(path: entry.files, message: "no file matches these data paths"))
      }
      for file in matched {
        guard let values = JSONStrings.values(of: Set(entry.keys), in: file.bytes) else {
          findings.append(Finding(path: file.path, message: "not well-formed JSON, so its data paths are not read"))
          continue
        }
        for value in values where !value.text.isEmpty {
          guard let path = RepositoryPaths.resolve(value.text, from: entry.root) else {
            findings.append(
              Finding(
                path: file.path, line: value.line,
                message: "\(value.key) names \(value.text), which is outside the repository"))
            continue
          }
          if !repository.contains(path) {
            findings.append(
              Finding(
                path: file.path, line: value.line, message: "\(value.key) names \(value.text), which is not there"))
          }
        }
      }
    }
    return findings
  }
}
