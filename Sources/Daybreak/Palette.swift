// Settings and the timer editor share the colours of the sky.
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
  var text: Color { isLight ? hex(0x30212a) : hex(0xfff9f5) }
  var muted: Color { text.opacity(0.78) }
  var key: Color { muted }
  var rule: Color { text.opacity(0.14) }
  var rowHover: Color { accent.opacity(0.09) }
  var selected: Color { accent.opacity(isLight ? 0.13 : 0.16) }
  var surface: Color { accent.opacity(0.065) }
  var surfaceBorder: Color { accent.opacity(0.18) }
  var menuBg: Color { isLight ? hex(0xfff7ee) : hex(0x222439) }
  var quietSky: RadialGradient {
    RadialGradient(
      colors: isLight ? [hex(0xffdfba), hex(0xfff2e4)] : [hex(0x28375b), hex(0x131c31)],
      center: UnitPoint(x: 0.86, y: 0), startRadius: 0, endRadius: 264)
  }
  var menuBorder: Color { rule }
  var accent: Color { isLight ? hex(0x864422) : hex(0xffdcab) }
  var switchLitTrack: Color { isLight ? hex(0xad5127) : hex(0xffc98d) }
  var switchLitThumb: Color { isLight ? .white : hex(0x38252b) }
  var switchOffTrack: Color { isLight ? hex(0x958781) : hex(0x62667c) }
}
