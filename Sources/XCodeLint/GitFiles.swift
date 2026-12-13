import Foundation

enum GitFiles {
  struct Failure: Error, Equatable, CustomStringConvertible {
    let description: String
  }

  // What `git ls-files -z` prints: each path ends with a NUL byte, and no path is quoted.
  static func parse(_ output: [UInt8]) -> [String] {
    output.split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
  }

  static func paths(in root: URL, environment: [String: String]? = nil) throws -> [String] {
    parse(
      try run(["ls-files", "-z", "--cached", "--others", "--exclude-standard"], in: root, environment: environment))
  }

  static func run(_ arguments: [String], in directory: URL, environment: [String: String]? = nil) throws -> [UInt8] {
    let errorURL = FileManager.default.temporaryDirectory.appending(path: "XCodeLint-\(UUID().uuidString).err")
    guard FileManager.default.createFile(atPath: errorURL.path(percentEncoded: false), contents: nil) else {
      throw Failure(description: "git: cannot create a file for its messages")
    }
    defer { try? FileManager.default.removeItem(at: errorURL) }
    let errorHandle = try FileHandle(forWritingTo: errorURL)
    let output = Pipe()
    let process = Process()
    process.executableURL = URL(filePath: "/usr/bin/env")
    process.arguments = ["git"] + arguments
    process.currentDirectoryURL = directory
    process.environment = environment
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = errorHandle
    do {
      try process.run()
    } catch {
      throw Failure(description: "git: cannot run: \(error)")
    }
    let data = try output.fileHandleForReading.readToEnd() ?? Data()
    process.waitUntilExit()
    try errorHandle.close()
    guard process.terminationStatus == 0 else {
      let message = (try? String(contentsOf: errorURL, encoding: .utf8)) ?? ""
      throw Failure(
        description: "git \(arguments[0]) failed: \(message.trimmingCharacters(in: .whitespacesAndNewlines))")
    }
    return [UInt8](data)
  }
}
