import Foundation
import Testing
@testable import Daybreak

@Suite struct SessionTests {
  let start = Date(timeIntervalSinceReferenceDate: 0)

  @Test func launchRespectsDeadlinesAndExplicitOverrides() {
    let timer = Session(start: start, end: start.addingTimeInterval(60))
    var saved: [String: Any] = [keepAwakeKey: true, Session.key: timer.stored]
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
    let unlimited = sessionAtLaunch(in: [keepAwakeKey: true], askedOn: false, now: start)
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
    #expect(Session.restore(timer.stored, at: start.addingTimeInterval(45)) == timer)
    #expect(Session.restore(timer.extended().stored, at: start) == timer.extended())
    #expect(Session.restore(timer.stored, at: timer.end) == nil)
    #expect(Session.restore(["end": timer.end], at: start) == nil)
  }

  @Test func customTimes() {
    for bad in ["", "0", "-1", "1.5", "1441", "text"] {
      #expect(CustomTime.minutes(bad).deadline(from: start) == nil)
    }
    #expect(CustomTime.minutes("1").deadline(from: start) == start.addingTimeInterval(60))
    #expect(CustomTime.minutes("1440").deadline(from: start) == start.addingTimeInterval(86400))
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = TimeZone(secondsFromGMT: 0)!
    let target = CustomTime.until(start.addingTimeInterval(600))
    #expect(target.deadline(from: start, calendar: utc) == start.addingTimeInterval(600))
    #expect(target.deadline(from: start.addingTimeInterval(600), calendar: utc) == start.addingTimeInterval(87000))
  }

  @Test func timerPreferences() {
    let empty = [String: Any]()
    #expect(TimerOption.controls.enabled(in: empty))
    #expect(TimerOption.count.enabled(in: empty))
    #expect(!TimerOption.seconds.enabled(in: empty))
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
  }
}
