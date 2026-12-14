enum Rules {
  // Without the repository's paths, the files read are all there is.
  static func check(
    _ files: [LintFile], _ settings: Settings = Settings(), repository: RepositoryPaths? = nil
  ) -> [Finding] {
    let sorted = byPath(files)
    let paths = repository ?? RepositoryPaths(sorted.map(\.path))
    var findings = duplicates(sorted)
    findings += requiredFiles(sorted, required: settings.required)
    findings += licence(sorted, licence: settings.licence)
    findings += changelog(sorted)
    findings += trackingMarkers(sorted, docs: settings.docs)
    findings += planWording(sorted, docs: settings.docs)
    findings += commentBlocks(sorted)
    findings += siblingPaths(sorted)
    findings += prefixedNames(sorted)
    findings += propertyLists(sorted)
    findings += placeholders(sorted)
    findings += assetCatalogues(sorted)
    findings += typeFiles(sorted, sources: settings.sources)
    findings += links(sorted, repository: paths)
    findings += codeSpanPaths(sorted, reading: settings.codeSpans, roots: settings.pathRoots, repository: paths)
    findings += dataPaths(sorted, settings.dataPaths, repository: paths)
    return findings
  }

  private static func precedes(_ first: LintFile, _ second: LintFile) -> Bool {
    first.path.utf8.lexicographicallyPrecedes(second.path.utf8)
  }

  // Byte order, never the order of a locale; a list that is in order is not sorted again.
  static func byPath(_ files: [LintFile]) -> [LintFile] {
    var index = 1
    while index < files.count {
      if precedes(files[index], files[index - 1]) {
        return files.sorted(by: precedes)
      }
      index += 1
    }
    return files
  }
}
