// The `daybreak` command:
//   daybreak on | off | toggle            keep the Mac awake, stop, or switch between the two
//   daybreak status                       print on or off
//   daybreak shell-init                   zsh completion, for eval "$(daybreak shell-init)" in zshrc
//   daybreak --help | -h | --version      the usage, or the version
// Typed with no arguments in a terminal, it prints the usage too, instead of starting a second menu bar app.

import AppKit

/// Completion for zsh: the commands, and nothing after one.
let shellInit = """
  _daybreak() {
    (( CURRENT == 2 )) && compadd on off toggle status shell-init
  }
  (( $+functions[compdef] )) && compdef _daybreak daybreak
  """

/// What to do about keeping the Mac awake.
enum Turn: String, Equatable {
  case on, off, toggle
}

/// What the arguments ask for. Working it out is `parseCommandLine`; doing it is `runCommandLine`.
enum CommandLineAction: Equatable {
  case notCommandLine  // not for the command line: go on as the menu bar app
  case help
  case version
  case shellInit
  case turn(Turn)
  case status
  case fail(String)
}

let usageText = """
  Usage:
    daybreak on | off | toggle            keep the Mac awake, stop, or switch between the two
    daybreak status                       print on or off
    daybreak shell-init                   zsh completion, for eval "$(daybreak shell-init)" in zshrc
    daybreak --help | -h | --version      this text, or the version
  """

let shortUsage = "Usage: daybreak on | off | toggle | status"

/// Works out what `arguments` (without the program's name) ask for, touching nothing.
func parseCommandLine(_ arguments: [String]) -> CommandLineAction {
  // Anything that starts as an option and is not one of these is left for the debug commands,
  // or was put there by macOS when it started the app.
  guard let first = arguments.first else { return .notCommandLine }
  switch first {
  case "--help", "-h": return .help
  case "--version": return .version
  default: break
  }
  guard !first.hasPrefix("-") else { return .notCommandLine }

  let action: CommandLineAction
  switch first {
  case "shell-init": action = .shellInit
  case "status": action = .status
  default:
    guard let turn = Turn(rawValue: first) else { return .fail("daybreak: no command named \(first)\n\(shortUsage)") }
    action = .turn(turn)
  }
  // None of the commands takes anything after it.
  return arguments.count == 1 ? action : .fail(shortUsage)
}

/// Whether the Mac is to be kept awake after `turn`, when it is or is not now.
func turned(_ turn: Turn, from awake: Bool) -> Bool {
  switch turn {
  case .on: true
  case .off: false
  case .toggle: !awake
  }
}

/// The version of the app this binary belongs to. Run through the Homebrew link, the binary has
/// no bundle of its own, so the Info.plist is looked for next to `Contents/MacOS` as well.
func appVersion() -> String? {
  func version(_ info: [String: Any]?) -> String? { info?["CFBundleShortVersionString"] as? String }
  if let found = version(Bundle.main.infoDictionary) { return found }
  guard let contents = realExecutable()?.deletingLastPathComponent().deletingLastPathComponent() else { return nil }
  return version(NSDictionary(contentsOf: contents.appendingPathComponent("Info.plist")) as? [String: Any])
}

/// Where this binary really is, behind any link it was run through.
func realExecutable() -> URL? {
  guard let executable = Bundle.main.executablePath ?? CommandLine.arguments.first else { return nil }
  return URL(fileURLWithPath: executable).resolvingSymlinksInPath()
}

/// The app this binary is inside of, if it is inside one: `Daybreak.app/Contents/MacOS/Daybreak`.
func enclosingApp(of executable: URL?) -> URL? {
  guard let executable else { return nil }
  let app = executable.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
  return app.pathExtension == "app" ? app : nil
}

/// The menu bar app, if it is running. This process is not it: it is the command.
func runningApp() -> NSRunningApplication? {
  NSRunningApplication.runningApplications(withBundleIdentifier: appIdentifier).first {
    $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
  }
}

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data((message + "\n").utf8))
  exit(1)
}

/// Runs the command line, if the arguments are one. Returns when they are not, to go on as the
/// menu bar app.
func runCommandLine() {
  let arguments = Array(CommandLine.arguments.dropFirst())

  // The command run through its link has no bundle identifier, while the app started by the
  // system or by `open` has one; so a bare `daybreak` with none was typed in a terminal.
  if arguments.isEmpty, Bundle.main.bundleIdentifier == nil {
    print(usageText)
    exit(0)
  }

  switch parseCommandLine(arguments) {
  case .notCommandLine:
    return
  case .help:
    print(usageText)
    exit(0)
  case .version:
    print(appVersion().map { "daybreak \($0)" } ?? "daybreak (unknown version)")
    exit(0)
  case .shellInit:
    print(shellInit)
    exit(0)
  case .fail(let message):
    fail(message)
  case .status:
    // Only the running app holds the Mac awake, so without it the answer is off whatever was set.
    print(runningApp() != nil && keepAwake() ? "on" : "off")
    exit(0)
  case .turn(let turn):
    let running = runningApp() != nil
    let awake = turned(turn, from: running && keepAwake())
    if running {
      // The app does the turning, and writes it down itself.
      DistributedNotificationCenter.default().postNotificationName(
        awake ? turnOnNotification : turnOffNotification, object: nil, userInfo: nil, deliverImmediately: true)
    } else {
      // The app reads this when it starts. To keep the Mac awake it has to be started.
      settings.set(awake, forKey: keepAwakeKey)
      settings.synchronize()
      if awake {
        guard let app = enclosingApp(of: realExecutable()) else {
          fail("daybreak: Daybreak is not running, and this command is not inside Daybreak.app to open it.")
        }
        let done = DispatchSemaphore(value: 0)
        var problem: Error?
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        configuration.arguments = [turnOnArgument]
        NSWorkspace.shared.openApplication(at: app, configuration: configuration) { _, error in
          problem = error
          done.signal()
        }
        _ = done.wait(timeout: .now() + 10)
        if let problem { fail("daybreak: could not open Daybreak: \(problem.localizedDescription)") }
      }
    }
    print(awake ? "on" : "off")
    exit(0)
  }
}
