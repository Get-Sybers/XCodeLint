extension Rules {
  // A catalogue holds asset sets and the plain folders that group them. A file outside any set is no asset, and an
  // Icon Composer icon inside a catalogue is not the app icon, which Xcode reads from an icon beside it.
  static func assetCatalogues(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    var icons: Set<String> = []
    for file in byPath(files) {
      let parts = file.path.split(separator: "/", omittingEmptySubsequences: false)
      guard let catalogue = parts.firstIndex(where: { $0.hasSuffix(".xcassets") }), catalogue < parts.count - 1
      else { continue }
      var grouped = true
      for index in (catalogue + 1)..<(parts.count - 1) {
        let folder = parts[index]
        if folder.hasSuffix(".icon") {
          let path = parts[...index].joined(separator: "/")
          if icons.insert(path).inserted {
            findings.append(Finding(path: path, message: "an Icon Composer icon inside an asset catalogue"))
          }
          grouped = false
          break
        }
        if let dot = folder.lastIndex(of: "."), dot != folder.startIndex, folder.index(after: dot) != folder.endIndex {
          grouped = false
          break
        }
      }
      if grouped && parts[parts.count - 1] != "Contents.json" {
        findings.append(Finding(path: file.path, message: "a file in an asset catalogue outside any asset set"))
      }
    }
    return findings
  }
}
