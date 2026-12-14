// Turning Daybreak on and off, and the menu bar sun that shows which it is.

import AppKit

extension Keeper {
  /// A click on the menu bar item opens the panel. The other mouse button, or a click with ⌥
  /// or ⌃ held, turns Daybreak on or off at once.
  @objc func clicked() {
    let event = NSApp.currentEvent
    let direct =
      event?.type == .rightMouseDown || event?.modifierFlags.contains(.option) == true
      || event?.modifierFlags.contains(.control) == true
    if direct {
      hide()
      toggleAwake()
    } else {
      toggle()
    }
  }

  @objc func toggleAwake() {
    setAwake(!keepAwake())
  }

  func restoreSession() {
    let launch = sessionAtLaunch(
      in: settings, askedOn: CommandLine.arguments.contains(turnOnArgument), now: Date())
    setAwake(launch.awake, session: launch.timer)
  }

  func setAwake(_ awake: Bool, session next: Session? = nil) {
    session = awake ? next : nil
    settings.set(session?.stored, forKey: Session.key)
    settings.set(awake, forKey: keepAwakeKey)
    apply()
  }

  func selectDuration(_ duration: AwakeDuration) {
    let now = Date()
    setAwake(
      true, session: duration.seconds.map { Session(start: now, end: now.addingTimeInterval($0), preset: duration) })
  }

  @objc func clockChanged(_ notification: Notification) {
    checkDeadline()
    refreshCountdown()
    syncPanelRefreshTimer()
  }

  func checkDeadline() {
    awakeTimer?.invalidate()
    awakeTimer = nil
    guard let session else { return }
    guard session.end > Date() else { return setAwake(false) }
    let timer = Timer(fire: session.end, interval: 0, repeats: false) { [weak self] _ in self?.checkDeadline() }
    RunLoop.main.add(timer, forMode: .common)
    awakeTimer = timer
  }

  func refreshCountdown() {
    let now = Date()
    statusItem.button?.title = TimerOption.count.enabled() ? session.map { " " + $0.menuText(at: now) } ?? "" : ""
    render()
  }

  func syncPanelRefreshTimer() {
    panelRefreshTimer?.invalidate()
    panelRefreshTimer = nil
    guard let session, window != nil || TimerOption.count.enabled() else { return }
    // With only the menu bar visible, wake up at the next change of the displayed minute.
    let remaining = session.remaining(at: Date())
    guard remaining > 0 else { return }
    let unit: Double = window == nil && remaining > 60 ? 60 : 1
    let delay = remaining - (ceil(remaining / unit) - 1) * unit
    let timer = Timer(timeInterval: max(0.05, delay), repeats: false) { [weak self] _ in
      self?.refreshCountdown()
      self?.syncPanelRefreshTimer()
    }
    RunLoop.main.add(timer, forMode: .common)
    panelRefreshTimer = timer
  }

  func toggleDisplay() {
    settings.set(!keepDisplayOn(), forKey: keepDisplayOnKey)
    apply()
  }

  /// Holds what the settings ask for, then shows it in the menu bar and the panel. If macOS
  /// refuses, Daybreak goes back to off and says so.
  func apply() {
    if !power.hold(wantedHold(awake: keepAwake(), display: keepDisplayOn())) {
      session = nil
      settings.removeObject(forKey: Session.key)
      settings.set(false, forKey: keepAwakeKey)
      power.hold(nil)
      let alert = NSAlert()
      alert.messageText = tr("The Mac could not be kept awake.")
      alert.informativeText = tr("macOS refused the request.")
      NSApp.activate(ignoringOtherApps: true)
      alert.runModal()
    }
    animateSun(to: power.held == nil ? 0 : 1)
    checkDeadline()
    syncPanelRefreshTimer()
    refreshCountdown()
  }

  /// Animates the menu bar sun below (0) or above (1) the horizon, one frame per tick. The change is
  /// instant when Reduce Motion is on.
  func animateSun(to target: CGFloat) {
    sunAnimation?.invalidate()
    sunAnimation = nil
    let draw = { [weak self] in
      guard let self else { return }
      self.statusItem.button?.image = menuBarFrame(daylight: self.daylight)
    }
    guard daylight != target, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
      daylight = target
      return draw()
    }
    let duration = 0.3
    let rate = 1.0 / 60
    let timer = Timer(timeInterval: rate, repeats: true) { [weak self] timer in
      guard let self else { return timer.invalidate() }
      let step = CGFloat(rate / duration)
      self.daylight = target > self.daylight ? min(self.daylight + step, target) : max(self.daylight - step, target)
      draw()
      if self.daylight == target {
        timer.invalidate()
        self.sunAnimation = nil
      }
    }
    RunLoop.main.add(timer, forMode: .common)
    sunAnimation = timer
  }
}
