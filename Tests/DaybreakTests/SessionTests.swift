import Foundation
import Testing

@testable import Daybreak

@Suite struct SessionTests {
  let start = Date(timeIntervalSinceReferenceDate: 0)

  @Test func launchRespectsDeadlinesAndExplicitOverrides() {
    let timer = Session(start: start, end: start.addingTimeInterval(60))
    // Default (When opened = Off) starts off even if a previous session was saved.
    #expect(!sessionAtLaunch(in: [keepAwakeKey: true, Session.key: timer.stored], askedOn: false, now: start).awake)

    var saved: [String: Any] = [whenOpenedKey: "asLeft", keepAwakeKey: true, Session.key: timer.stored]
    let resumed = sessionAtLaunch(in: saved, askedOn: false, now: start.addingTimeInterval(42))
    #expect(resumed.awake)
    #expect(resumed.timer?.remaining(at: start.addingTimeInterval(42)) == 18)
    #expect(!sessionAtLaunch(in: saved, askedOn: false, now: timer.end).awake)
    saved[keepAwakeKey] = false
    #expect(!sessionAtLaunch(in: saved, askedOn: false, now: start).awake)
    saved[keepAwakeKey] = true
    saved[Session.key] = "invalid"
    #expect(!sessionAtLaunch(in: saved, askedOn: false, now: start).awake)
    saved[whenOpenedKey] = "on"
    let forced = sessionAtLaunch(in: saved, askedOn: false, now: timer.end)
    #expect(forced.awake && forced.timer == nil)
    saved[whenOpenedKey] = "off"
    #expect(!sessionAtLaunch(in: saved, askedOn: false, now: start).awake)
    let command = sessionAtLaunch(in: saved, askedOn: true, now: timer.end)
    #expect(command.awake && command.timer == nil)
    let unlimited = sessionAtLaunch(in: [whenOpenedKey: "asLeft", keepAwakeKey: true], askedOn: false, now: start)
    #expect(unlimited.awake && unlimited.timer == nil)
  }

  @Test func progressAndDeadline() {
    let timer = Session(start: start, end: start.addingTimeInterval(3600), preset: .hour1)
    #expect(timer.elapsed(at: start.addingTimeInterval(-1)) == 0)
    #expect(timer.elapsed(at: start.addingTimeInterval(1800)) == 0.5)
    #expect(timer.elapsed(at: start.addingTimeInterval(3700)) == 1)
    #expect(timer.remaining(at: start.addingTimeInterval(3700)) == 0)
    #expect(timer.extended().start == start)
    #expect(timer.extended().end == start.addingTimeInterval(4500))
    #expect(timer.extended().preset == nil)
    #expect(timer.menuText(at: timer.end.addingTimeInterval(-60.1)) == "2m")
    #expect(timer.menuText(at: timer.end.addingTimeInterval(-60)) == "1m")
    #expect(timer.menuText(at: timer.end.addingTimeInterval(-1)) == "1s")
    #expect(timer.menuText(at: start) == "1h")
    let long = Session(start: start, end: start.addingTimeInterval(36000))
    #expect(long.menuText(at: start) == "10h")
    #expect(long.menuText(at: start.addingTimeInterval(1800)) == "9h 30m")
    let multiDay = Session(start: start, end: start.addingTimeInterval(2 * 86400 + 4 * 3600))
    #expect(multiDay.menuText(at: start) == "2d 4h")
    #expect(multiDay.menuText(at: start.addingTimeInterval(4 * 3600)) == "2d")
    #expect(Session.restore(timer.stored, at: start.addingTimeInterval(45)) == timer)
    #expect(Session.restore(timer.extended().stored, at: start) == timer.extended())
    #expect(Session.restore(timer.stored, at: timer.end) == nil)
    #expect(Session.restore(["end": timer.end], at: start) == nil)
  }

  @Test func customTimes() {
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(secondsFromGMT: 0)!
    for bad in [
      "", "0", "-1", "1.5", "365d", "365d 1m", "8760h", "525600", "1.5h 10m", "1.5d 2h", "24:00", "12:60", "text",
    ] {
      #expect(CustomTime.parse(bad, from: start, calendar: utc) == nil)
    }
    #expect(CustomTime.parse("1", from: start, calendar: utc)?.deadline == start.addingTimeInterval(60))
    #expect(CustomTime.parse("45m", from: start, calendar: utc)?.deadline == start.addingTimeInterval(2700))
    #expect(CustomTime.parse("1h", from: start, calendar: utc)?.deadline == start.addingTimeInterval(3600))
    #expect(CustomTime.parse("1h 30m", from: start, calendar: utc)?.deadline == start.addingTimeInterval(5400))
    #expect(CustomTime.parse("1h30", from: start, calendar: utc)?.deadline == start.addingTimeInterval(5400))
    #expect(CustomTime.parse("1.5h", from: start, calendar: utc)?.deadline == start.addingTimeInterval(5400))
    #expect(CustomTime.parse("2d", from: start, calendar: utc)?.deadline == start.addingTimeInterval(172800))
    #expect(CustomTime.parse("1.5d", from: start, calendar: utc)?.deadline == start.addingTimeInterval(129600))
    #expect(CustomTime.parse("2d 4h 30m", from: start, calendar: utc)?.deadline == start.addingTimeInterval(189000))
    #expect(
      CustomTime.parse("364d 23h 59m", from: start, calendar: utc)?.deadline
        == start.addingTimeInterval(Double(CustomTime.maxMinutes) * 60))
    #expect(CustomTime.parse("00:10", from: start, calendar: utc)?.deadline == start.addingTimeInterval(600))
    #expect(
      CustomTime.parse("00:10", from: start.addingTimeInterval(600), calendar: utc)?.deadline
        == start.addingTimeInterval(87000))
  }

  @Test func timerPreferences() {
    let empty = [String: Any]()
    #expect(!TimerOption.controls.enabled(in: empty))
    #expect(!TimerOption.count.enabled(in: empty))
    #expect(TimerOption.seconds.enabled(in: empty))
    for key in TimerOption.allCases {
      for value in [true, false] { #expect(key.enabled(in: [key.rawValue: value]) == value) }
    }
  }

  @Test func sunDescendsAndMovesWest() {
    let points = (0...100).map { SunPosition(day: 1, elapsed: Double($0) / 100).center }
    for (a, b) in zip(points, points.dropFirst()) {
      #expect(a.x < b.x)
      #expect(a.y < b.y)
    }
    #expect(SunPosition(day: 0, elapsed: nil).intensity == 0)
    #expect(SunPosition(day: 1, elapsed: nil).center.x == 182)
    // Blending between unlimited (timed = 0) and a timed session (timed = 1) moves smoothly without jumps.
    let unlimited = SunPosition(day: 1, timed: 0, elapsed: 0).center
    let mid = SunPosition(day: 1, timed: 0.5, elapsed: 0).center
    let timedStart = SunPosition(day: 1, timed: 1, elapsed: 0).center
    #expect(abs(mid.x - (unlimited.x + timedStart.x) / 2) < 0.01)
    #expect(abs(mid.y - (unlimited.y + timedStart.y) / 2) < 0.01)
  }
}
