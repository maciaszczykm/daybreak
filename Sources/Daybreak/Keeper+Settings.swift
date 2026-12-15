// What the settings' controls do.

import AppKit
import ServiceManagement

extension Keeper {
  /// Opens the menu of a setting, by its id, or puts it away with nil.
  func openDropdown(_ id: String?) {
    dropdown = id
    render()
  }

  /// Changes the interface's language at once: nil follows the Mac again.
  func setLanguage(_ language: String?) {
    settings.set(language, forKey: languageKey)
    polish = currentLanguage() == "pl"
    render()
    statusItem.button?.image = menuBarFrame(daylight: daylight)  // what VoiceOver says of it is in the language too
  }

  /// Picks what Daybreak does the next time it opens; what it does now stays.
  func setWhenOpened(_ opening: Opening) {
    settings.set(opening.rawValue, forKey: whenOpenedKey)
    render()
  }

  /// Turns ⌃⌥D on or off. If another app holds those keys, it stays off and says so.
  func toggleShortcut() {
    let on = !shortcutOn
    if on && !setShortcut({ [weak self] in self?.toggleAwake() }) {
      setShortcut(nil)
      let alert = NSAlert()
      alert.messageText =
        polish
        ? "Nie udało się włączyć skrótu \(shortcutTitle)." : "The \(shortcutTitle) shortcut could not be turned on."
      alert.informativeText = tr("Another app may be using it.")
      NSApp.activate(ignoringOtherApps: true)
      alert.runModal()
      return render()
    }
    if !on { setShortcut(nil) }
    settings.set(on, forKey: shortcutKey)
    render()
  }

  func toggleLogin() {
    let service = SMAppService.mainApp
    do {
      if service.status == .enabled { try service.unregister() } else { try service.register() }
    } catch {
      NSAlert(error: error).runModal()
    }
    render()
  }
}
