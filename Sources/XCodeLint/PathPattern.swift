// A pattern is a path prefix; a component that is `*` stands for any one component of the path.
enum PathPattern {
  static func matches(_ pattern: String, _ path: String) -> Bool {
    guard pattern.contains("*") else {
      return path.utf8.starts(with: pattern.utf8)
    }
    let wanted = pattern.split(separator: "/", omittingEmptySubsequences: false)
    let parts = path.split(separator: "/", omittingEmptySubsequences: false)
    let folders = pattern.hasSuffix("/") ? wanted.dropLast() : wanted[...]
    guard parts.count > folders.count || (!pattern.hasSuffix("/") && parts.count == folders.count) else {
      return false
    }
    for (part, want) in zip(parts, folders) where want != "*" && part != want {
      return false
    }
    return true
  }
}
