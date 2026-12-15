// The keyboard shortcut that turns keeping awake on or off from any app: ⌃⌥D, while it is turned on.

import Carbon.HIToolbox

/// Whether ⌃⌥D works. Off unless turned on: it takes the keys from every other app.
let shortcutKey = "Shortcut"

var shortcutOn: Bool { settings.bool(forKey: shortcutKey) }

/// The shortcut as the settings name it: whole, and key by key.
let shortcutTitle = "⌃⌥D"
let shortcutKeys = ["⌃", "⌥", "D"]

private var hotKey: EventHotKeyRef?
private var hotKeyHandler: EventHandlerRef?
private var hotKeyAction: (() -> Void)?  // main thread only

/// Has ⌃⌥D run `action` from any app, or stops it with nil. Returns false if macOS would not
/// give the keys to Daybreak. Carbon's hot keys need no Accessibility permission.
@discardableResult
func setShortcut(_ action: (() -> Void)?) -> Bool {
  if let hotKey { UnregisterEventHotKey(hotKey) }
  hotKey = nil
  hotKeyAction = action
  guard action != nil else { return true }
  if hotKeyHandler == nil {
    var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    // Carbon calls this on the main thread, where the action belongs.
    let status = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, _ in
        hotKeyAction?()
        return noErr
      }, 1, &pressed, nil, &hotKeyHandler)
    guard status == noErr else { return false }
  }
  let id = EventHotKeyID(signature: 0x4441_5942, id: 1)  // "DAYB"
  let status = RegisterEventHotKey(
    UInt32(kVK_ANSI_D), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hotKey)
  if status != noErr { hotKey = nil }
  return status == noErr
}
