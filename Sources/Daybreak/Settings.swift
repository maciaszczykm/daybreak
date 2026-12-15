// Where the app's settings are kept, and the ones that say what it does.

import Foundation

let appIdentifier = "io.github.maciaszczykm.daybreak"

/// The app's settings. The `daybreak` command, run through its link, has no identifier of its
/// own, so it opens the app's settings by name; the app itself may not open its own that way.
let settings: UserDefaults =
  Bundle.main.bundleIdentifier == appIdentifier ? .standard : UserDefaults(suiteName: appIdentifier) ?? .standard

/// What a setting is read from: the app's settings, or a plain dictionary in the tests, which
/// then write nothing to this Mac.
protocol SettingsSource {
  func object(forKey key: String) -> Any?
}

extension UserDefaults: SettingsSource {}

extension Dictionary: SettingsSource where Key == String, Value == Any {
  func object(forKey key: String) -> Any? { self[key] }
}

/// Whether the Mac is kept awake. Off until turned on, and remembered between starts.
let keepAwakeKey = "KeepAwake"

func keepAwake(in source: SettingsSource = settings) -> Bool {
  source.object(forKey: keepAwakeKey) as? Bool ?? false
}

/// Whether the display is kept on as well while the Mac is kept awake. On unless turned off;
/// while off, the display may sleep and lock, and the Mac goes on working behind it.
let keepDisplayOnKey = "KeepDisplayOn"

func keepDisplayOn(in source: SettingsSource = settings) -> Bool {
  source.object(forKey: keepDisplayOnKey) as? Bool ?? true
}

/// Whether Daybreak has already applied its first-launch default for Open at login.
let openAtLoginInitializedKey = "OpenAtLoginInitialized"

/// What Daybreak does when it opens: comes back as it was left, or is on or off whatever that was.
enum Opening: String {
  case asLeft, on, off
}

let whenOpenedKey = "WhenOpened"

func whenOpened(in source: SettingsSource = settings) -> Opening {
  (source.object(forKey: whenOpenedKey) as? String).flatMap(Opening.init) ?? .off
}

/// Whether to keep the Mac awake from the start. `left` is how Daybreak was left; `askedOn`, that
/// `daybreak on` opened it, which wins over the setting.
func awakeAtStart(_ opening: Opening, left: Bool, askedOn: Bool) -> Bool {
  askedOn || opening == .on || (opening == .asLeft && left)
}

/// How long to keep the Mac awake when turned on from the panel.
enum AwakeDuration: String, CaseIterable, Equatable {
  case forever = "forever"
  case minutes30 = "30m"
  case hour1 = "1h"
  case hours2 = "2h"

  /// How many seconds to stay awake, or nil for indefinitely.
  var seconds: TimeInterval? {
    switch self {
    case .forever: nil
    case .minutes30: 30 * 60
    case .hour1: 60 * 60
    case .hours2: 2 * 60 * 60
    }
  }

  var label: String {
    switch self {
    case .forever: "∞"
    case .minutes30: "30m"
    case .hour1: "1h"
    case .hours2: "2h"
    }
  }
}

enum TimerOption: String, CaseIterable {
  case controls = "ShowTimerControls"
  case count = "ShowTimeRemaining"
  case seconds = "ShowSeconds"

  func enabled(in source: SettingsSource = settings) -> Bool {
    source.object(forKey: rawValue) as? Bool ?? (self == .seconds)
  }
}
