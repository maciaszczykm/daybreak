// Settings share the colours of the sky: warm amber by day, moonlit blue at night.
import SwiftUI

func hex(_ value: UInt32) -> Color {
  Color(red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
}

func blend(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
  var result: UInt32 = 0
  for shift in [0, 8, 16] {
    let from = Double((a >> shift) & 255)
    let to = Double((b >> shift) & 255)
    result |= UInt32((from + (to - from) * t).rounded()) << shift
  }
  return result
}

struct Theme {
  let isLight: Bool
  static func forScheme(_ scheme: ColorScheme) -> Theme { Theme(isLight: scheme == .light) }
  var text: Color { isLight ? hex(0x30212a) : hex(0xf4f8ff) }
  var muted: Color { isLight ? text.opacity(0.64) : hex(0xd8e5ff).opacity(0.64) }
  var key: Color { muted }
  var rule: Color { text.opacity(0.14) }
  var rowHover: Color { accent.opacity(isLight ? 0.11 : 0.14) }
  var selected: Color { accent.opacity(isLight ? 0.14 : 0.20) }
  var surface: Color { accent.opacity(isLight ? 0.065 : 0.08) }
  var surfaceBorder: Color { accent.opacity(isLight ? 0.16 : 0.18) }
  var menuBg: Color { isLight ? hex(0xfff7ee) : hex(0x1b2640) }
  var quietSky: RadialGradient {
    RadialGradient(
      colors: isLight ? [hex(0xffdfba), hex(0xfff2e4)] : [hex(0x28375b), hex(0x131c31)],
      center: UnitPoint(x: 0.86, y: 0), startRadius: 0, endRadius: 264)
  }
  var menuBorder: Color { surfaceBorder }
  var accent: Color { isLight ? hex(0x864422) : hex(0xbcd6ff) }
  var switchLitTrack: Color { isLight ? hex(0xad5127) : hex(0x9cc2ff) }
  var switchLitThumb: Color { isLight ? .white : hex(0x182849) }
  var switchOffTrack: Color { isLight ? text.opacity(0.22) : accent.opacity(0.18) }
  var switchOffThumb: Color { isLight ? .white : hex(0xebf3ff).opacity(0.78) }
}
