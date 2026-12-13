// What XCodeLint asks Xcode of a project and of a package; the tests answer for Xcode.
protocol XcodeQueries: Sendable {
  // Throws XcodeProject.Unreadable when Xcode cannot read the project.
  func targets(of project: String) throws -> [String]

  // The build settings of each target, by its name.
  func settings(of project: String) throws -> [String: [String: String]]

  func products(ofPackage path: String) throws -> [String]
}
