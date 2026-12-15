// Keeping the Mac awake: one power assertion, held while Daybreak is on.

import IOKit.pwr_mgt

/// What is kept from sleeping: the Mac alone, or its display as well.
enum Hold: Equatable {
  case mac, display
}

/// What to hold for the settings as they are: nothing while Daybreak is off.
func wantedHold(awake: Bool, display: Bool) -> Hold? {
  awake ? (display ? .display : .mac) : nil
}

/// Asks macOS not to sleep, and returns what to give back to let it. Nil if macOS refuses.
/// An assertion is a request any app may make, with no special permission: it stops the sleep
/// that comes from nobody using the Mac, and ends by itself if the app quits or crashes.
func takeAssertion(_ hold: Hold) -> IOPMAssertionID? {
  let type =
    hold == .display ? kIOPMAssertionTypePreventUserIdleDisplaySleep : kIOPMAssertionTypePreventUserIdleSystemSleep
  var id = IOPMAssertionID(0)
  let status = IOPMAssertionCreateWithName(
    type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "Daybreak is turned on" as CFString, &id)
  return status == kIOReturnSuccess ? id : nil
}

func releaseAssertion(_ id: IOPMAssertionID) {
  IOPMAssertionRelease(id)
}

/// The assertion held at the moment, if any. Taking and giving back come in from outside, so
/// that tests need not keep a Mac awake.
final class PowerHold {
  private(set) var held: Hold?
  private var id: IOPMAssertionID?
  private let take: (Hold) -> IOPMAssertionID?
  private let release: (IOPMAssertionID) -> Void

  init(
    take: @escaping (Hold) -> IOPMAssertionID? = takeAssertion,
    release: @escaping (IOPMAssertionID) -> Void = releaseAssertion
  ) {
    self.take = take
    self.release = release
  }

  /// Holds `wanted` from now on, or nothing. Returns false if macOS refused, and then what was
  /// held before still is. The new assertion is taken before the old one is given back, so the
  /// Mac is never free to sleep in between.
  @discardableResult
  func hold(_ wanted: Hold?) -> Bool {
    guard wanted != held else { return true }
    var taken: IOPMAssertionID?
    if let wanted {
      guard let id = take(wanted) else { return false }
      taken = id
    }
    if let id { release(id) }
    id = taken
    held = wanted
    return true
  }
}
