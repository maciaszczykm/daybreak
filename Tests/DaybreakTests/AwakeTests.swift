import IOKit.pwr_mgt
import Testing

@testable import Daybreak

/// Stands in for macOS: hands out assertions, and writes down what was taken and given back.
private final class FakePower {
  var log: [String] = []
  var refuses = false
  private var next: IOPMAssertionID = 1

  func take(_ hold: Hold) -> IOPMAssertionID? {
    guard !refuses else { return nil }
    defer { next += 1 }
    log.append("take \(hold) \(next)")
    return next
  }

  func release(_ id: IOPMAssertionID) { log.append("release \(id)") }

  func hold() -> PowerHold { PowerHold(take: take, release: release) }
}

@Suite struct AwakeTests {
  @Test func nothingIsHeldWhileOff() {
    #expect(wantedHold(awake: false, display: true) == nil)
    #expect(wantedHold(awake: false, display: false) == nil)
  }

  @Test func theDisplayIsHeldOnlyIfAsked() {
    #expect(wantedHold(awake: true, display: true) == .display)
    #expect(wantedHold(awake: true, display: false) == .mac)
  }

  @Test func turningOnTakesOneAssertionAndOffGivesItBack() {
    let power = FakePower()
    let hold = power.hold()
    #expect(hold.held == nil)
    #expect(hold.hold(.display))
    #expect(hold.held == .display)
    #expect(hold.hold(nil))
    #expect(hold.held == nil)
    #expect(power.log == ["take display 1", "release 1"])
  }

  @Test func askingForWhatIsHeldDoesNothing() {
    let power = FakePower()
    let hold = power.hold()
    hold.hold(.mac)
    hold.hold(.mac)
    hold.hold(nil)
    hold.hold(nil)
    #expect(power.log == ["take mac 1", "release 1"])
  }

  // The Mac must not be free to sleep for a moment while the display's switch is flipped.
  @Test func theNewAssertionIsTakenBeforeTheOldIsGivenBack() {
    let power = FakePower()
    let hold = power.hold()
    hold.hold(.display)
    hold.hold(.mac)
    #expect(hold.held == .mac)
    #expect(power.log == ["take display 1", "take mac 2", "release 1"])
  }

  @Test func aRefusalLeavesWhatWasHeld() {
    let power = FakePower()
    let hold = power.hold()
    hold.hold(.display)
    power.refuses = true
    #expect(!hold.hold(.mac))
    #expect(hold.held == .display)
    #expect(power.log == ["take display 1"])
    // Letting go needs nothing from macOS, so it still works.
    #expect(hold.hold(nil))
    #expect(power.log == ["take display 1", "release 1"])
  }

  @Test func aRefusalWhileOffStaysOff() {
    let power = FakePower()
    power.refuses = true
    let hold = power.hold()
    #expect(!hold.hold(.display))
    #expect(hold.held == nil)
    #expect(power.log.isEmpty)
  }
}
