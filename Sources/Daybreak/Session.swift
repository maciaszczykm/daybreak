// A deadline belongs to the session, even while the Mac is asleep or Daybreak is closed.
import Foundation

/// A saved timer that expired or cannot be read must never become an unlimited session.
func sessionAtLaunch(in source: SettingsSource, askedOn: Bool, now: Date) -> (awake: Bool, timer: Session?) {
  let opening = whenOpened(in: source)
  guard awakeAtStart(opening, left: keepAwake(in: source), askedOn: askedOn) else {
    return (false, nil)
  }
  guard opening == .asLeft, !askedOn, let saved = source.object(forKey: Session.key) else {
    return (true, nil)
  }
  let timer = Session.restore(saved, at: now)
  return (timer != nil, timer)
}

struct Session: Equatable {
  static let key = "TimedSession"
  let start: Date
  let end: Date
  var preset: AwakeDuration?

  func remaining(at now: Date) -> TimeInterval { max(0, end.timeIntervalSince(now)) }
  func elapsed(at now: Date) -> Double {
    let length = end.timeIntervalSince(start)
    guard length > 0 else { return 1 }
    return min(1, max(0, now.timeIntervalSince(start) / length))
  }

  func extended() -> Session { Session(start: start, end: end.addingTimeInterval(900)) }

  var stored: [String: Any] {
    var value: [String: Any] = ["start": start, "end": end]
    value["preset"] = preset?.rawValue
    return value
  }

  static func restore(_ value: Any?, at now: Date) -> Session? {
    guard let data = value as? [String: Any], let start = data["start"] as? Date, let end = data["end"] as? Date,
      start < end, end > now
    else { return nil }
    return Session(start: start, end: end, preset: (data["preset"] as? String).flatMap(AwakeDuration.init))
  }

  func menuText(at now: Date) -> String {
    let seconds = Int(ceil(remaining(at: now)))
    return seconds < 60 ? "\(seconds)s" : "\((seconds+59)/60)m"
  }
}

enum CustomTime {
  case minutes(String)
  case until(Date)
  func deadline(from now: Date, calendar: Calendar = .current) -> Date? {
    switch self {
    case .minutes(let string):
      guard let minutes = Int(string), (1...1440).contains(minutes) else { return nil }
      return now.addingTimeInterval(Double(minutes) * 60)
    case .until(let date):
      return calendar.nextDate(
        after: now, matching: calendar.dateComponents([.hour, .minute], from: date),
        matchingPolicy: .nextTimePreservingSmallerComponents)
    }
  }
}

func clock(_ date: Date) -> String {
  let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
  return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
}

func formatRemaining(_ interval: TimeInterval, seconds: Bool = false) -> String {
  let count = Int(ceil(max(0, interval)))
  let span: String
  if count < 60 {
    span = "\(count) s"
  } else if seconds {
    span = (count >= 3600 ? "\(count/3600):" : "") + String(format: "%02d:%02d", count / 60 % 60, count % 60)
  } else {
    let minutes = (count + 59) / 60
    var parts = [String]()
    if minutes >= 60 { parts.append("\(minutes/60) " + (polish ? "godz." : "hr")) }
    if minutes % 60 > 0 { parts.append("\(minutes%60) min") }
    span = parts.joined(separator: " ")
  }
  return polish ? "Jeszcze \(span)" : "\(span) left"
}

func dayPrefix(_ end: Date, now: Date, calendar: Calendar = .current) -> String {
  if calendar.isDate(now, inSameDayAs: end) { return "" }
  if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(tomorrow, inSameDayAs: end) {
    return tr("Tomorrow") + " · "
  }
  return end.formatted(date: .abbreviated, time: .omitted) + " · "
}
