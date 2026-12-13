extension Rules {
  private static let typeKinds: Set<Substring> = ["struct", "enum", "class", "actor", "protocol"]
  private static let modifiers: Set<Substring> = [
    "public", "package", "internal", "open", "final", "indirect", "nonisolated",
  ]

  private enum Declared {
    case type(String)
    case extending(String)
  }

  // What a line at the margin declares: a type that another file can name, or an extension of a type.
  private static func declared(_ line: [UInt8]) -> Declared? {
    guard let first = line.first, !Text.isSpace(first) else {
      return nil
    }
    var words = String(decoding: line, as: UTF8.self).split(separator: " ")[...]
    while let word = words.first, word.hasPrefix("@") || modifiers.contains(word) {
      words = words.dropFirst()
    }
    guard let keyword = words.first, let name = words.dropFirst().first else {
      return nil
    }
    let identifier = String(name.prefix { $0.isLetter || $0.isNumber || $0 == "_" })
    if identifier.isEmpty {
      return nil
    }
    if typeKinds.contains(keyword) {
      return .type(identifier)
    }
    return keyword == "extension" ? .extending(identifier) : nil
  }

  private static func isSource(_ path: String, sources: [String]) -> Bool {
    sources.contains { PathPattern.matches($0, path) }
  }

  private static func baseName(_ path: String) -> String {
    let name = path.split(separator: "/").last ?? ""
    return String(name.dropLast(".swift".utf8.count))
  }

  // A source file holds one type that another file can name, and has its name; a file of extensions is
  // Type+Concern.swift.
  static func typeFiles(_ files: [LintFile], sources: [String]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where isSource(file.path, sources: sources) && file.path.hasSuffix(".swift") {
      let base = baseName(file.path)
      var types: [(name: String, line: Int)] = []
      var extended: [(name: String, line: Int)] = []
      for (index, line) in Text.lines(file.bytes).enumerated() {
        switch declared(line) {
        case .type(let name): types.append((name, index + 1))
        case .extending(let name): extended.append((name, index + 1))
        case nil: break
        }
      }
      if types.count > 1 {
        findings.append(
          Finding(path: file.path, line: types[1].line, message: "a second top-level type; one type a file"))
      } else if let type = types.first {
        if type.name != base {
          findings.append(Finding(path: file.path, line: type.line, message: "the file is not named for its type"))
        }
        for other in extended where other.name != type.name {
          findings.append(
            Finding(
              path: file.path, line: other.line, message: "an extension of another type; it lives in Type+Concern.swift"
            ))
        }
      } else if let first = extended.first {
        let named = base.hasPrefix(first.name + "+") && base.utf8.count > first.name.utf8.count + 1
        if !named || extended.contains(where: { $0.name != first.name }) {
          findings.append(
            Finding(path: file.path, line: first.line, message: "a file of extensions is named Type+Concern.swift"))
        }
      }
    }
    return findings
  }
}
