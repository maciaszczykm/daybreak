import AppKit
import ServiceManagement

struct PanelState: Equatable {
  var awake = keepAwake()
  var display = keepDisplayOn()
  var session: Session?
  var now = Date()
  var controls = true
  var count = true
  var seconds = false
  var custom = false
  var samplePhase: Double?
  var title: String { tr(awake ? "Your Mac stays awake" : "Your Mac can sleep") }
  var detail: String {
    guard let session else { return "" }
    return dayPrefix(session.end, now: now) + formatRemaining(session.remaining(at: now), seconds: seconds)
  }
}
struct PanelActions {
  var toggleAwake: () -> Void = {}
  var toggleDisplay: () -> Void = {}
  var selectDuration: (AwakeDuration) -> Void = { _ in }
  var extend: () -> Void = {}
  var showCustom: () -> Void = {}
  var setDeadline: (Date) -> Void = { _ in }
  var toggleOption: (TimerOption) -> Void = { _ in }
  var showSettings: () -> Void = {}  // shows the settings, or hides them
  var toggleLogin: () -> Void = {}
  var toggleShortcut: () -> Void = {}
  var setWhenOpened: (Opening) -> Void = { _ in }
  var openDropdown: (String?) -> Void = { _ in }  // opens a setting's menu by its id, or puts it away
  var setLanguage: (String?) -> Void = { _ in }
  var quit: () -> Void = {}
}

/// The settings as the panel shows them.
struct PanelSettings {
  var login = SMAppService.mainApp.status == .enabled
  var shortcut = shortcutOn
  var opening = whenOpened()
  var language = pickedLanguage  // nil follows the Mac
  var dropdown: String? = nil  // the id of the setting whose menu is open
}
