// Daybreak's 364 × 454 point landscape. Only the sky and lighting change during a session.
import SwiftUI

struct SunPosition {
  let center: CGPoint
  let intensity: Double

  init(day: Double, elapsed: Double?) {
    self.init(day: day, timed: elapsed == nil ? 0 : 1, elapsed: elapsed ?? 0)
  }

  init(day: Double, timed: Double, elapsed: Double) {
    let rise = smooth((day - 0.29) / 0.71)
    let unlimited = CGPoint(x: 123 + 59 * rise, y: 248 - 81 * rise)
    let arc = CGPoint(
      x: 100 + (5 + 114 * elapsed) * rise, y: 248 - (107 - 37 * elapsed - 12 * elapsed * elapsed) * rise)
    let w = min(1, max(0, timed))
    center = CGPoint(x: unlimited.x + (arc.x - unlimited.x) * w, y: unlimited.y + (arc.y - unlimited.y) * w)
    intensity = smooth((rise - 0.18) / 0.77) * (1 - 0.45 * pow(elapsed * w, 3))
  }
}

private func smooth(_ value: Double) -> Double {
  let t = min(1, max(0, value))
  return t * t * (3 - 2 * t)
}

// A fixed seed keeps the forest and stars still across redraws and captures.
private struct Terrain {
  var seed = 5423
  mutating func random() -> Double {
    seed = seed * 16807 % 2147483647
    return Double(seed) / 2147483647
  }

  mutating func layer(_ index: Int) -> Path {
    let j = Double(index)
    let height = [191.0, 202, 219, 234, 256, 281][index]
    func y(_ u: Double) -> Double {
      let slope = height - abs(u - 179) * (0.14 + j * 0.019)
      return slope + sin(u / 39 + j * 1.6) * 8 + cos(u / 18 + j) * 3 + sin(u / 6.6 + j) * 1.1
    }
    var path = Path()
    path.move(to: CGPoint(x: -2, y: 465))
    for i in -2...367 {
      let u = Double(i)
      path.addLine(to: CGPoint(x: u, y: y(u) + random() * 1.5))
    }
    path.addLine(to: CGPoint(x: 367, y: 465))
    path.closeSubpath()
    guard index >= 3 else { return path }
    var u = -2.0
    while u < 368 {
      let base = y(u) + 2
      let h = (3 + random() * 21) * (j - 2) * 0.62 * (0.23 + pow(abs(u - 182) / 182, 1.8))
      for k in 0..<4 {
        let z = base - h + Double(k) * h * 0.19
        let w = h * (0.065 + Double(k) * 0.038)
        path.move(to: CGPoint(x: u, y: z))
        path.addLine(to: CGPoint(x: u + w, y: z + h * 0.47))
        path.addLine(to: CGPoint(x: u - w, y: z + h * 0.47))
        path.closeSubpath()
      }
      u += 1.3 + random() * 3
    }
    return path
  }

  static let scene: (stars: Path, hills: [Path]) = {
    var terrain = Terrain()
    var stars = Path()
    for _ in 0..<145 {
      let x = terrain.random() * 364, y = terrain.random() * 190
      let r = 0.28 + terrain.random() * 0.8
      let sparkle = terrain.random() > 0.94
      guard y > 46, hypot((x - 182) / 143, (y - 98) / 38) > 1 else { continue }
      stars.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
      if sparkle {
        stars.addRect(CGRect(x: x - 2, y: y - 0.3, width: 4, height: 0.6))
        stars.addRect(CGRect(x: x - 0.3, y: y - 2, width: 0.6, height: 4))
      }
    }
    return (stars, (0..<6).map { terrain.layer($0) })
  }()
}

struct Landscape: View, Animatable {
  var day: Double
  var timed: Double
  var elapsed: Double
  var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
    get { AnimatablePair(day, AnimatablePair(timed, elapsed)) }
    set {
      day = newValue.first
      timed = newValue.second.first
      elapsed = newValue.second.second
    }
  }
  var body: some View {
    Canvas { context, _ in
      let p = elapsed * min(1, max(0, timed))
      func color(_ night: UInt32, _ morning: UInt32, _ sunset: UInt32) -> Color {
        hex(blend(night, blend(morning, sunset, p), day))
      }
      let sky = Gradient(stops: [
        .init(color: color(0x111934, 0xffefdc, 0xf7b29f), location: 0),
        .init(color: color(0x293761, 0xffdbaf, 0xff997a), location: 0.46),
        .init(color: color(0x8e88b4, 0xffb45c, 0xee694c), location: 0.75),
        .init(color: color(0xc0a3b6, 0xf26640, 0xc44b51), location: 1),
      ])
      context.fill(
        Path(CGRect(x: 0, y: 0, width: 364, height: 454)),
        with: .linearGradient(sky, startPoint: .zero, endPoint: .init(x: 0, y: 268)))
      context.fill(Terrain.scene.stars, with: .color(.white.opacity(0.68 * pow(1 - day, 2))))

      let moon = smooth(1 - day / 0.66)
      let m = CGPoint(x: 253 - 43 * moon, y: 244 - 82 * moon)
      context.glow(m, 67, 60, moon * 0.32, 0xc8dfff)
      context.glow(.init(x: m.x - 8, y: m.y + 6), 30, 29, moon * 0.46, 0xfff6db)
      var crescent = context
      let disc = Path(ellipseIn: CGRect(x: m.x - 17, y: m.y - 17, width: 34, height: 34))
      crescent.clip(to: Path(ellipseIn: CGRect(x: m.x - 8, y: m.y - 20, width: 30, height: 30)), options: .inverse)
      crescent.fill(disc, with: .color(hex(0xfff5d5)))

      let sun = SunPosition(day: day, timed: timed, elapsed: elapsed)
      let center = sun.center
      context.glow(.init(x: center.x, y: 186), 225, 77, sun.intensity * 0.69, 0xffbb58)
      context.glow(center, 105, 95, sun.intensity * 0.88, 0xffdf7a)
      context.glow(center, 41, 41, sun.intensity, 0xfff3b4)
      context.fill(
        Path(ellipseIn: CGRect(x: center.x - 24, y: center.y - 24, width: 48, height: 48)),
        with: .linearGradient(
          Gradient(colors: [hex(0xfffef5), hex(0xfffacc), hex(0xffe391)]),
          startPoint: .init(x: center.x, y: center.y - 24), endPoint: .init(x: center.x, y: center.y + 24)))
      let layers: [(UInt32, UInt32)] = [
        (0x626b99, 0xe89868), (0x48547f, 0xd87351), (0x374268, 0xb05342), (0x2b3553, 0x873e37), (0x202941, 0x5f3031),
        (0x161d32, 0x3c2228),
      ]
      for (index, path) in Terrain.scene.hills.enumerated() {
        let layer = layers[index]
        context.fill(path, with: .color(hex(blend(layer.0, layer.1, day))))
        if index < 3 {
          var light = context
          light.clip(to: path)
          light.glow(
            .init(x: center.x, y: max(184, center.y)), 115 - Double(index) * 12, 43 + Double(index) * 5,
            sun.intensity * [0.7, 0.37, 0.15][index], 0xffda8c)
        }
      }
      let bottom = hex(blend(0x101729, 0x291c23, day))
      context.fill(
        Path(CGRect(x: 0, y: 253, width: 364, height: 205)),
        with: .linearGradient(
          Gradient(colors: [bottom.opacity(0), bottom]), startPoint: .init(x: 0, y: 253), endPoint: .init(x: 0, y: 454))
      )
    }
    .frame(width: 364, height: 454)
    .accessibilityHidden(true)
  }
}

extension GraphicsContext {
  func glow(_ center: CGPoint, _ width: Double, _ height: Double, _ strength: Double, _ tint: UInt32) {
    guard strength > 0 else { return }
    var copy = self
    copy.translateBy(x: center.x, y: center.y)
    copy.scaleBy(x: 1, y: height / width)
    let color = hex(tint)
    let gradient = Gradient(colors: [color.opacity(strength), color.opacity(strength * 0.48), color.opacity(0)])
    copy.fill(
      Path(CGRect(x: -width, y: -width, width: 2 * width, height: 2 * width)),
      with: .radialGradient(gradient, center: .zero, startRadius: 0, endRadius: width))
  }
}
