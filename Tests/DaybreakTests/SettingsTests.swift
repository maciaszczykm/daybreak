import Foundation
import Testing

@testable import Daybreak

@Suite struct SettingsTests {
  @Test func aNewInstallIsOffWithTheDisplayKeptOn() {
    let nothingSet: [String: Any] = [:]
    #expect(!keepAwake(in: nothingSet))
    #expect(keepDisplayOn(in: nothingSet))
  }

  @Test func whatWasSetIsReadBack() {
    let set: [String: Any] = [keepAwakeKey: true, keepDisplayOnKey: false]
    #expect(keepAwake(in: set))
    #expect(!keepDisplayOn(in: set))
  }

  // What is not a yes or a no, such as a setting written by hand, counts as not set.
  @Test func aSettingOfTheWrongKindIsLeftOut() {
    let odd: [String: Any] = [keepAwakeKey: "yes", keepDisplayOnKey: "no"]
    #expect(!keepAwake(in: odd))
    #expect(keepDisplayOn(in: odd))
  }

  @Test func itOpensAsItWasLeftUnlessToldOtherwise() {
    #expect(whenOpened(in: [String: Any]()) == .asLeft)
    #expect(whenOpened(in: [whenOpenedKey: "on"]) == .on)
    #expect(whenOpened(in: [whenOpenedKey: "off"]) == .off)
    #expect(whenOpened(in: [whenOpenedKey: "never"]) == .asLeft)
    #expect(whenOpened(in: [whenOpenedKey: true]) == .asLeft)
  }

  @Test(arguments: [false, true])
  func theStateAtStartFollowsTheSetting(left: Bool) {
    #expect(awakeAtStart(.asLeft, left: left, askedOn: false) == left)
    #expect(awakeAtStart(.on, left: left, askedOn: false))
    #expect(!awakeAtStart(.off, left: left, askedOn: false))
  }

  // `daybreak on` opened the app: that wins over the setting.
  @Test(arguments: [Opening.asLeft, .on, .off])
  func beingAskedToTurnOnWins(_ opening: Opening) {
    #expect(awakeAtStart(opening, left: false, askedOn: true))
  }

  // The app's settings must not be the test runner's own, or the command could not find them.
  @Test func theIdentifierIsTheOneInTheInfoPlist() throws {
    let plist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
      .deletingLastPathComponent().appendingPathComponent("Info.plist")
    let info = try #require(NSDictionary(contentsOf: plist))
    #expect(info["CFBundleIdentifier"] as? String == appIdentifier)
  }

  @Test func durationPresetsHaveExpectedSpans() {
    #expect(AwakeDuration.forever.seconds == nil)
    #expect(AwakeDuration.minutes30.seconds == 1800)
    #expect(AwakeDuration.hour1.seconds == 3600)
    #expect(AwakeDuration.hours2.seconds == 7200)

  }
}
