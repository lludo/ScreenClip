import XCTest

@testable import ScreenClipCore

final class CommandCancellationTests: XCTestCase {
  func testCancellingTheTaskStopsTheChildProcess() async throws {
    let started = Date()
    let task = Task {
      try await CommandRunner.run("/bin/sleep", ["30"], timeout: 60)
    }
    try await Task.sleep(nanoseconds: 300_000_000)
    task.cancel()
    do {
      _ = try await task.value
      XCTFail("A cancelled command should throw.")
    } catch is CancellationError {
    }
    XCTAssertLessThan(Date().timeIntervalSince(started), 10)
  }

  /// Foundation ends the app with an uncatchable exception for these; they must throw instead.
  func testArgumentsFoundationCannotTakeThrowInsteadOfCrashing() async throws {
    let tooMany = Array(repeating: "x", count: CommandRunner.maxArguments + 1)
    let limit = try await CommandRunner.run("/usr/bin/true", Array(tooMany.dropLast()))
    XCTAssertEqual(limit.status, 0)
    for (arguments, environment) in [
      (tooMany, nil), (["a\u{0}b"], nil), ([], ["NAME": "a\u{0}b"]),
    ] as [([String], [String: String]?)] {
      do {
        _ = try await CommandRunner.run("/usr/bin/true", arguments, environment: environment)
        XCTFail("Expected an error for \(arguments.count) arguments.")
      } catch is ScreenClipError {
      }
    }
  }

  func testBatchedCommandsRunEveryPath() async throws {
    let paths = (0..<(CommandRunner.pathBatchSize * 2 + 1)).map { "p\($0)" }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    try await CommandRunner.checkedInBatches("/usr/bin/touch", [], paths: paths, cwd: directory.path)
    XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path).count, paths.count)
  }

  func testGitHubCLIFallsBackWhenTheSavedPathIsGone() {
    var settings = AppSettings()
    settings.ghPath = "/nonexistent/gh"
    XCTAssertNotEqual(AgentDetector.ghPath(settings), "/nonexistent/gh")
  }
}
