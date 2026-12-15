// The app's delegate: what it keeps, and how it starts. What it does is in the Keeper+ files.

import AppKit
import ServiceManagement
import SwiftUI

/// The panel's window. A borderless window refuses the keyboard unless told otherwise.
final class PanelWindow: NSPanel {
  override var canBecomeKey: Bool { true }
}

/// What the `daybreak` command sends to the running app, as distributed notifications.
let turnOnNotification = Notification.Name("\(appIdentifier).on")
let turnOffNotification = Notification.Name("\(appIdentifier).off")

/// What the command opens the app with when it was not running and is to keep the Mac awake.
let turnOnArgument = "--turn-on"

enum PanelPage { case home, settings }

final class Keeper: NSObject, NSApplicationDelegate, NSWindowDelegate {
  var statusItem: NSStatusItem!
  var window: PanelWindow?  // set while the panel is open
  var hosting: NSHostingView<PanelView>?
  var monitors: [Any] = []
  var page: PanelPage = .home
  var custom = false
  var pageAnimation: Timer?
  var dropdown: String?  // the id of the setting whose menu is open
  var lastClose = Date.distantPast
  let power = PowerHold()
  var session: Session?
  var awakeTimer: Timer?
  var panelRefreshTimer: Timer?
  var daylight: CGFloat = 0  // 0 at night, 1 by day
  var sunAnimation: Timer?

  func applicationDidFinishLaunching(_ notification: Notification) {
    // Positions count from the right edge of the screen, so a large one puts the icon left of the
    // other menu bar icons. Only set once: after that macOS remembers where the user drags it.
    let positionKey = "NSStatusItem Preferred Position Daybreak"
    if UserDefaults.standard.object(forKey: positionKey) == nil {
      UserDefaults.standard.set(10_000, forKey: positionKey)
    }
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    statusItem.autosaveName = "Daybreak"
    statusItem.button?.image = menuBarFrame(daylight: 0)
    statusItem.button?.imagePosition = .imageLeading
    statusItem.button?.font = .menuBarFont(ofSize: 0)
    statusItem.button?.target = self
    statusItem.button?.action = #selector(clicked)
    statusItem.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])

    if Bundle.main.bundleIdentifier == appIdentifier, !settings.bool(forKey: openAtLoginInitializedKey) {
      settings.set(true, forKey: openAtLoginInitializedKey)
      try? SMAppService.mainApp.register()
    }

    restoreSession()
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(clockChanged(_:)), name: NSWorkspace.didWakeNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(clockChanged(_:)), name: .NSSystemClockDidChange, object: nil)

    if shortcutOn { setShortcut { [weak self] in self?.toggleAwake() } }

    // `daybreak on` and `daybreak off` in a terminal reach the running app this way.
    for (name, awake) in [(turnOnNotification, true), (turnOffNotification, false)] {
      DistributedNotificationCenter.default().addObserver(
        forName: name, object: nil, queue: .main
      ) { [weak self] _ in
        self?.setAwake(awake, session: self?.session)
      }
    }
  }
}
