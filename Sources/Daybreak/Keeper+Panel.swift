// Showing, hiding and redrawing the panel, and its keys.

import AppKit
import SwiftUI

extension Keeper {
  func toggle() {
    if window != nil { return hide() }
    // A click on the icon while the panel is open may close it first; do not open it again.
    if Date().timeIntervalSince(lastClose) > 0.25 { show() }
  }

  func show() {
    guard let button = statusItem.button, let anchor = button.window else { return }
    page = .home
    custom = false
    dropdown = nil

    let hosting = NSHostingView(rootView: makePanelView())
    let size = hosting.fittingSize
    let window = PanelWindow(
      contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = true
    window.level = .popUpMenu
    window.collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
    window.isReleasedWhenClosed = false
    window.contentView = hosting
    window.delegate = self
    self.window = window

    // Under the icon, left edges aligned, and kept on the screen.
    var origin = NSPoint(x: anchor.frame.minX, y: anchor.frame.minY - 5 - size.height)
    if let screen = anchor.screen?.visibleFrame {
      origin.x = max(screen.minX + 8, min(origin.x, screen.maxX - size.width - 8))
    }
    // The panel fades in while it settles down into place.
    let settles = panelMoves
    let frame = NSRect(origin: origin, size: size)
    window.setFrame(settles ? frame.offsetBy(dx: 0, dy: 6) : frame, display: true)
    window.alphaValue = settles ? 0 : 1
    self.window = window
    self.hosting = hosting
    window.makeKeyAndOrderFront(nil)
    if settles {
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0.2
        context.timingFunction = CAMediaTimingFunction(name: .easeOut)
        window.animator().alphaValue = 1
        window.animator().setFrame(frame, display: true)
      }
    }
    DispatchQueue.main.async { button.highlight(true) }
    syncPanelRefreshTimer()

    // A click anywhere outside the panel closes it. Clicks in other apps only reach a global monitor.
    if let monitor = NSEvent.addGlobalMonitorForEvents(
      matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in self?.hide() })
    {
      monitors.append(monitor)
    }
    if let monitor = NSEvent.addLocalMonitorForEvents(
      matching: [.keyDown],
      handler: { [weak self] event in
        guard let self, event.window === self.window else { return event }
        return self.handleKey(event) ? nil : event
      })
    {
      monitors.append(monitor)
    }
  }

  func hide() {
    guard let window else { return }
    pageAnimation?.invalidate()
    pageAnimation = nil
    self.window = nil  // first: closing makes the window give up the keyboard, which calls back here
    hosting = nil
    syncPanelRefreshTimer()
    monitors.forEach(NSEvent.removeMonitor)
    monitors = []
    lastClose = Date()
    window.orderOut(nil)
    statusItem.button?.highlight(false)
  }

  func windowDidResignKey(_ notification: Notification) {
    hide()
  }

  /// Keep both pages alive while the landscape and the window height change together.
  func navigate(to destination: PanelPage) {
    guard let hosting, page != destination else { return }
    let start = hosting.rootView.pageProgress ?? (page == .home ? 0.0 : 1.0)
    pageAnimation?.invalidate()
    pageAnimation = nil
    page = destination
    dropdown = nil
    let transition = PageTransition(from: start, to: destination == .home ? 0 : 1)
    guard panelMoves, start != transition.to else { return render() }

    var initial = destination == .home ? hosting.rootView : makePanelView()
    initial.pageProgress = start
    displayPanel(initial)
    let began = ProcessInfo.processInfo.systemUptime
    let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
      guard let self, var page = self.hosting?.rootView else { return timer.invalidate() }
      let fraction = transition.progress(after: ProcessInfo.processInfo.systemUptime - began)
      if fraction == transition.to || !panelMoves {
        timer.invalidate()
        self.pageAnimation = nil
        self.render()
      } else {
        page.pageProgress = fraction
        self.displayPanel(page)
      }
    }
    pageAnimation = timer
    RunLoop.main.add(timer, forMode: .common)
  }

  func showSettings() {
    navigate(to: page == .settings ? .home : .settings)
  }

  /// Redraws the panel, if it is open, keeping its top left corner in place if its height changes.
  func render() {
    guard let hosting else { return }
    var next = makePanelView()
    if pageAnimation != nil {
      next.pageProgress = hosting.rootView.pageProgress
      if page == .home {
        next.settings = hosting.rootView.settings
      }
    }
    displayPanel(next)
  }

  func displayPanel(_ panel: PanelView) {
    guard let window, let hosting else { return }
    let anchor = window.frame
    hosting.rootView = panel
    let size = hosting.fittingSize
    let frame = NSRect(x: anchor.minX, y: anchor.maxY - size.height, width: size.width, height: size.height)
    if frame != window.frame {
      window.setFrame(frame, display: true)
      window.invalidateShadow()
    }
  }

  func makePanelView() -> PanelView {
    let awake = power.held != nil
    let defaultInput: String = {
      guard let session else { return "45m" }
      let minutes = max(1, Int(ceil(session.remaining(at: Date()) / 60)))
      if minutes >= 1440 {
        let d = minutes / 1440
        let h = (minutes % 1440) / 60
        return h == 0 ? "\(d)d" : "\(d)d \(h)h"
      }
      if minutes >= 60 {
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
      }
      return "\(minutes)m"
    }()
    return PanelView(
      state: PanelState(
        awake: awake, display: keepDisplayOn(), session: session, controls: TimerOption.controls.enabled(),
        count: TimerOption.count.enabled(), seconds: TimerOption.seconds.enabled(), custom: custom,
        customInput: defaultInput),
      actions: PanelActions(
        toggleAwake: { [weak self] in self?.toggleAwake() },
        toggleDisplay: { [weak self] in self?.toggleDisplay() },
        selectDuration: { [weak self] duration in
          self?.custom = false
          self?.selectDuration(duration)
        },
        showCustom: { [weak self] in
          guard let self else { return }
          self.custom.toggle()
          self.render()
        },
        setDeadline: { [weak self] end in
          guard let self else { return }
          let now = Date()
          guard self.custom, end > now else { return }
          self.custom = false
          self.setAwake(true, session: Session(start: now, end: end))
        },
        toggleOption: { [weak self] option in
          let next = !option.enabled()
          settings.set(next, forKey: option.rawValue)
          if option == .controls, !next { self?.custom = false }
          self?.syncPanelRefreshTimer()
          self?.refreshCountdown()
        },
        showSettings: { [weak self] in self?.showSettings() },
        toggleLogin: { [weak self] in self?.toggleLogin() },
        toggleShortcut: { [weak self] in self?.toggleShortcut() },
        setWhenOpened: { [weak self] opening in self?.setWhenOpened(opening) },
        openDropdown: { [weak self] id in self?.openDropdown(id) },
        setLanguage: { [weak self] language in self?.setLanguage(language) },
        quit: { NSApp.terminate(nil) }),
      settings: page == .settings ? PanelSettings(dropdown: dropdown) : nil)
  }

  /// The panel's keys: space or return to turn Daybreak on or off, ⌘, for the settings, escape
  /// to close. Returns whether the key was used.
  func handleKey(_ event: NSEvent) -> Bool {
    let command = event.modifierFlags.contains(.command)
    switch event.keyCode {
    case 53:  // escape puts an open menu away first, then settings or custom timer, then the panel
      if dropdown != nil {
        openDropdown(nil)
      } else if page != .home {
        navigate(to: .home)
      } else if custom {
        custom = false
        render()
      } else {
        hide()
      }
    case 36, 76, 49:  // return, enter, space
      guard page == .home, !custom else { return false }
      if pageAnimation != nil { return true }
      toggleAwake()
    default:
      let key = event.charactersIgnoringModifiers ?? ""
      if command, key == "," {
        showSettings()
      } else if command, key == "q" {
        NSApp.terminate(nil)
      } else {
        return false
      }
    }
    return true
  }
}
