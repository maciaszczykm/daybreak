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
    if seconds < 60 { return "\(seconds)s" }
    let minutes = (seconds + 59) / 60
    if minutes < 60 { return "\(minutes)m" }
    let hours = minutes / 60
    if hours < 24 {
      let rem = minutes % 60
      return rem == 0 ? "\(hours)h" : "\(hours)h \(rem)m"
    }
    let days = hours / 24
    let remHours = hours % 24
    return remHours == 0 ? "\(days)d" : "\(days)d \(remHours)h"
  }
}

struct ParsedCustomTime: Equatable {
  enum Kind: Equatable {
    case duration(Int)
    case clock
  }

  let deadline: Date
  let kind: Kind

  func preview(from now: Date, calendar: Calendar = .current) -> String {
    let prefix = dayPrefix(deadline, now: now, calendar: calendar)
    switch kind {
    case .duration:
      return prefix + tr("Until") + " " + clock(deadline)
    case .clock:
      return prefix + formatSpan(deadline.timeIntervalSince(now))
    }
  }
}

enum CustomTime {
  /// Maximum duration: strictly less than one year (365 days = 525,600 minutes).
  static let maxMinutes = 365 * 24 * 60 - 1

  private static func groups(matching pattern: String, in text: String) -> [String?]? {
    guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
    let range = NSRange(text.startIndex..., in: text)
    guard let match = regex.firstMatch(in: text, range: range) else { return nil }
    return (1..<match.numberOfRanges).map { index in
      let capture = match.range(at: index)
      guard capture.location != NSNotFound, let swiftRange = Range(capture, in: text) else { return nil }
      return String(text[swiftRange])
    }
  }

  /// Parses a duration (`45`, `45m`, `1h 30m`, `2d`, `1d 6h`) or 24-hour clock time (`18:30`, `8:00`).
  static func parse(_ raw: String, from now: Date, calendar: Calendar = .current) -> ParsedCustomTime? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard !trimmed.isEmpty else { return nil }

    // 24-hour clock time: HH:MM
    if let parts = groups(matching: #"^(\d{1,2}):(\d{2})$"#, in: trimmed),
      let hourText = parts[0], let minuteText = parts[1],
      let hour = Int(hourText), let minute = Int(minuteText),
      (0...23).contains(hour), (0...59).contains(minute),
      let date = calendar.nextDate(
        after: now, matching: DateComponents(hour: hour, minute: minute),
        matchingPolicy: .nextTimePreservingSmallerComponents)
    {
      return ParsedCustomTime(deadline: date, kind: .clock)
    }

    // Days with optional hours and/or minutes: 2d, 1.5d, 2d 4h, 1d 2h 30m, 2d 30m
    if let parts = groups(
      matching:
        #"^(\d+(?:\.\d+)?)\s*(?:d|day|days|dni|dzień)(?:\s*(\d+)\s*(?:h|hr|hrs|g|godz\.?))?(?:\s*(\d+)\s*(?:m|min)?)?$"#,
      in: trimmed),
      let dayText = parts[0], let days = Double(dayText)
    {
      if (parts[1] != nil || parts[2] != nil), dayText.contains(".") { return nil }
      let extraHours = parts[1].flatMap(Int.init) ?? 0
      let extraMinutes = parts[2].flatMap(Int.init) ?? 0
      let minutes = Int((days * 1440).rounded()) + extraHours * 60 + extraMinutes
      guard (1...maxMinutes).contains(minutes) else { return nil }
      return ParsedCustomTime(deadline: now.addingTimeInterval(Double(minutes) * 60), kind: .duration(minutes))
    }

    // Hours with optional minutes: 1h, 1h 30m, 1h30, 1.5h, 48h, 2g
    if let parts = groups(
      matching: #"^(\d+(?:\.\d+)?)\s*(?:h|hr|hrs|g|godz\.?)(?:\s*(\d+)\s*(?:m|min)?)?$"#, in: trimmed),
      let hourText = parts[0], let hours = Double(hourText)
    {
      if parts[1] != nil, hourText.contains(".") { return nil }
      let extraMinutes = parts[1].flatMap(Int.init) ?? 0
      let minutes = Int((hours * 60).rounded()) + extraMinutes
      guard (1...maxMinutes).contains(minutes) else { return nil }
      return ParsedCustomTime(deadline: now.addingTimeInterval(Double(minutes) * 60), kind: .duration(minutes))
    }

    // Plain minutes: 45, 45m, 45 min
    if let parts = groups(matching: #"^(\d+)\s*(?:m|min)?$"#, in: trimmed),
      let minuteText = parts[0], let minutes = Int(minuteText), (1...maxMinutes).contains(minutes)
    {
      return ParsedCustomTime(deadline: now.addingTimeInterval(Double(minutes) * 60), kind: .duration(minutes))
    }

    return nil
  }
}

func clock(_ date: Date) -> String {
  let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
  return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
}

func formatSpan(_ interval: TimeInterval, seconds: Bool = false) -> String {
  let count = Int(ceil(max(0, interval)))
  if count < 60 {
    return "\(count) s"
  }
  if seconds {
    let days = count / 86400
    let rem = count % 86400
    if days > 0 {
      return "\(days)d " + String(format: "%02d:%02d:%02d", rem / 3600, rem / 60 % 60, rem % 60)
    }
    return (count >= 3600 ? "\(count/3600):" : "") + String(format: "%02d:%02d", count / 60 % 60, count % 60)
  }
  let minutes = (count + 59) / 60
  let days = minutes / 1440
  let hours = (minutes % 1440) / 60
  let remMinutes = minutes % 60
  var parts = [String]()
  if days > 0 {
    parts.append("\(days) " + (polish ? (days == 1 ? "dzień" : "dni") : (days == 1 ? "day" : "days")))
  }
  if hours > 0 { parts.append("\(hours) " + (polish ? "godz." : "hr")) }
  if remMinutes > 0 { parts.append("\(remMinutes) min") }
  return parts.joined(separator: " ")
}

func formatRemaining(_ interval: TimeInterval, seconds: Bool = false) -> String {
  let span = formatSpan(interval, seconds: seconds)
  return polish ? "Jeszcze \(span)" : "\(span) left"
}

func dayPrefix(_ end: Date, now: Date, calendar: Calendar = .current) -> String {
  if calendar.isDate(now, inSameDayAs: end) { return "" }
  if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(tomorrow, inSameDayAs: end) {
    return tr("Tomorrow") + " · "
  }
  return end.formatted(date: .abbreviated, time: .omitted) + " · "
}
