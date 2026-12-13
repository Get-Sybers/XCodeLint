import Foundation

// Its messages go to a file, so that a command that writes much to both streams cannot block on a full pipe.
enum Subprocess {
  struct Output: Sendable, Equatable {
    let status: Int32
    let output: [UInt8]
    let errors: String
  }

  struct Failure: Error, Equatable, CustomStringConvertible {
    let description: String
  }

  static func run(
    _ executable: String, _ arguments: [String], in directory: URL, environment: [String: String]? = nil
  ) throws -> Output {
    let errorURL = FileManager.default.temporaryDirectory.appending(path: "XCodeLint-\(UUID().uuidString).err")
    guard FileManager.default.createFile(atPath: errorURL.path(percentEncoded: false), contents: nil) else {
      throw Failure(description: "\(executable): cannot create a file for its messages")
    }
    defer { try? FileManager.default.removeItem(at: errorURL) }
    let errorHandle = try FileHandle(forWritingTo: errorURL)
    let output = Pipe()
    let process = Process()
    process.executableURL = URL(filePath: executable)
    process.arguments = arguments
    process.currentDirectoryURL = directory
    process.environment = environment
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = errorHandle
    do {
      try process.run()
    } catch {
      throw Failure(description: "\(executable): cannot run: \(error)")
    }
    let data = try output.fileHandleForReading.readToEnd() ?? Data()
    process.waitUntilExit()
    try errorHandle.close()
    let errors = (try? String(contentsOf: errorURL, encoding: .utf8)) ?? ""
    return Output(status: process.terminationStatus, output: [UInt8](data), errors: errors)
  }
}
