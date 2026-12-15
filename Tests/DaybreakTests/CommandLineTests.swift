import Foundation
import Testing

@testable import Daybreak

@Suite struct CommandLineTests {
  @Test(arguments: [["--help"], ["-h"], ["--help", "extra"]])
  func helpFlags(_ arguments: [String]) {
    #expect(parseCommandLine(arguments) == .help)
  }

  @Test func versionFlag() {
    #expect(parseCommandLine(["--version"]) == .version)
  }

  @Test(arguments: [
    [], ["--snapshot", "x.png"], ["--snapshot-label", "x.png"], ["--lang", "pl"], ["--sample"], ["--on"], ["--off"],
    ["--no-display"], [turnOnArgument], ["--settings"], ["--dropdown", "language"], ["--dark"], ["-psn_0_12345"],
  ])
  func debugFlagsAndNothingGoOnAsTheApp(_ arguments: [String]) {
    #expect(parseCommandLine(arguments) == .notCommandLine)
  }

  @Test func theCommands() {
    #expect(parseCommandLine(["on"]) == .turn(.on))
    #expect(parseCommandLine(["off"]) == .turn(.off))
    #expect(parseCommandLine(["toggle"]) == .turn(.toggle))
    #expect(parseCommandLine(["status"]) == .status)
    #expect(parseCommandLine(["shell-init"]) == .shellInit)
  }

  @Test func anUnknownCommandIsNamedAndRefused() {
    #expect(parseCommandLine(["sleep"]) == .fail("daybreak: no command named sleep\n\(shortUsage)"))
    // Commands are written as they are listed, not in capitals.
    #expect(parseCommandLine(["ON"]) == .fail("daybreak: no command named ON\n\(shortUsage)"))
  }

  @Test(arguments: [["on", "now"], ["status", "--verbose"], ["toggle", "off"], ["shell-init", "zsh"]])
  func nothingMayFollowACommand(_ arguments: [String]) {
    #expect(parseCommandLine(arguments) == .fail(shortUsage))
  }

  @Test func turningEndsWhereItSays() {
    for awake in [false, true] {
      #expect(turned(.on, from: awake))
      #expect(!turned(.off, from: awake))
      #expect(turned(.toggle, from: awake) == !awake)
    }
  }

  @Test func theAppAroundTheBinaryIsFound() {
    let inside = URL(fileURLWithPath: "/Applications/Daybreak.app/Contents/MacOS/Daybreak")
    #expect(enclosingApp(of: inside)?.path == "/Applications/Daybreak.app")
    // A binary built by `swift build` alone is in no app.
    #expect(enclosingApp(of: URL(fileURLWithPath: "/work/.build/release/Daybreak")) == nil)
    #expect(enclosingApp(of: nil) == nil)
  }

  @Test func completionOffersEveryCommand() {
    for command in ["on", "off", "toggle", "status", "shell-init"] {
      #expect(shellInit.contains(" \(command)"), "\(command) is missing from the completion")
      #expect(usageText.contains("\(command)"), "\(command) is missing from the usage")
    }
  }
}
