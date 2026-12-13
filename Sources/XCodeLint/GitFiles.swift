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
    let ran: Subprocess.Output
    do {
      ran = try Subprocess.run("/usr/bin/env", ["git"] + arguments, in: directory, environment: environment)
    } catch {
      throw Failure(description: "git: cannot run: \(error)")
    }
    guard ran.status == 0 else {
      throw Failure(
        description: "git \(arguments[0]) failed: \(ran.errors.trimmingCharacters(in: .whitespacesAndNewlines))")
    }
    return ran.output
  }
}
