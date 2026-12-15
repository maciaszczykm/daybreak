// Respect Reduce Motion and render deterministic snapshots.

import AppKit
import SwiftUI

/// Set for snapshots, which are still pictures: everything is drawn as it comes to rest.
var stillPanel = false

/// Whether the panel may move: not in a snapshot, and not when Reduce Motion is on.
var panelMoves: Bool { !stillPanel && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

/// The landscape and the main button share the same daylight curve.
var daylightTransition: Animation? { panelMoves ? .easeInOut(duration: 1.45) : nil }

/// How switches move when Daybreak is turned on or off; nil where nothing may move.
var turning: Animation? { panelMoves ? .easeInOut(duration: 0.28) : nil }

/// Only this transparent overlay redraws at flight speed. The night sky sleeps between meteors.
struct SkyLife: View {
  let awake: Bool
  @ViewState private var birdsFlying = false
  @ViewState private var meteor: Date? = nil
  @ViewState private var right = false
  @ViewState private var start = Date()

  var body: some View {
    ZStack {
      // Birds keep gliding while fading in/out across the full daylight transition.
      TimelineView(.animation(minimumInterval: 1 / 30, paused: !panelMoves || !birdsFlying)) { tick in
        Canvas { context, _ in
          if awake || birdsFlying {
            drawBirds(&context, time: panelMoves ? tick.date.timeIntervalSince(start) : 0)
          }
        }
      }
      .opacity(awake ? 1 : 0)
      .animation(daylightTransition, value: awake)

      TimelineView(.animation(minimumInterval: 1 / 30, paused: !panelMoves || awake || meteor == nil)) { tick in
        Canvas { context, _ in
          if !awake, let meteor {
            drawStar(&context, time: tick.date.timeIntervalSince(meteor))
          }
        }
      }
    }
    .frame(width: 364, height: 200).allowsHitTesting(false).accessibilityHidden(true)
    .task(id: awake) {
      meteor = nil
      guard panelMoves else {
        birdsFlying = awake
        return
      }
      if awake {
        if !birdsFlying { start = Date() }
        birdsFlying = true
        return
      }
      do {
        // Keep birds flying until the 1.45s sunset fade completes, then pause the timeline.
        if birdsFlying {
          try await Task.sleep(for: .seconds(1.5))
          birdsFlying = false
        }
        try await Task.sleep(for: .seconds(1.2))
        while !Task.isCancelled {
          right = Bool.random()
          meteor = Date()
          try await Task.sleep(for: .seconds(0.9))
          meteor = nil
          try await Task.sleep(for: .seconds(Double.random(in: 12...25)))
        }
      } catch { return }
    }
  }

  private func drawStar(_ context: inout GraphicsContext, time: Double) {
    let t = max(0, min(time / 0.89, 1))
    let u = 1 - pow(1 - t, 1.4)
    func point(_ f: Double) -> CGPoint { CGPoint(x: right ? 345 - 108 * f : 19 + 108 * f, y: 50 + 25 * f) }
    let end = point(u), tail = point(max(0, u - 0.36 * sin(t * .pi)))
    context.opacity = min(1, min(t * 6, (1 - t) * 2.1))
    var line = Path()
    line.move(to: tail)
    line.addLine(to: end)
    context.stroke(
      line, with: .linearGradient(Gradient(colors: [.white.opacity(0), .white]), startPoint: tail, endPoint: end),
      lineWidth: 1.15)
    context.glow(end, 6, 6, 0.9, 0xc8dfff)
  }

  private func drawBirds(_ context: inout GraphicsContext, time: Double) {
    let center = 402 - (time * 20 + 137).truncatingRemainder(dividingBy: 444)
    for k in 0..<3 {
      let phase = time * (0.94 + 0.08 * Double(k)) + Double(k) * 2.15
      let x = center + [0.0, 21, 39][k] + 3 * sin(phase * 0.56)
      let y = 137 + [0.0, -7, 4][k] + 3 * sin(phase) + 4 * cos(x / 53)
      let span = [6.5, 4.6, 5.3][k]
      let burst = min(1, max(0, (sin(phase * 1.6) + 0.25) * 1.6))
      let h = 0.27 + burst * (0.15 + 0.57 * sin(time * (13 + Double(k) * 0.8) + Double(k) * 1.9))
      var bird = context
      bird.opacity = max(0, min(1, min(x - 9, 355 - x) / 45)) * 0.84
      bird.translateBy(x: x, y: y)
      bird.rotate(by: .radians(0.13 * sin(phase - 0.6)))
      bird.scaleBy(x: span, y: span)
      var path = Path()
      path.move(to: .init(x: -1, y: -h))
      path.addCurve(
        to: .init(x: 0, y: -0.08), control1: .init(x: -0.56, y: -h - 0.12), control2: .init(x: -0.22, y: -0.27))
      path.addCurve(
        to: .init(x: 1, y: -h * 0.8), control1: .init(x: 0.26, y: -0.32), control2: .init(x: 0.62, y: -h * 0.8 - 0.14))
      path.addQuadCurve(to: .init(x: 0, y: 0.17), control: .init(x: 0.38, y: -h * 0.6))
      path.addQuadCurve(to: .init(x: -1, y: -h), control: .init(x: -0.44, y: -h * 0.78))
      bird.fill(path, with: .color(hex(0x45272a)))
    }
  }
}

/// Blend the pages' natural heights so the menu bar edge stays fixed, even with presets hidden.
struct PanelPages: Layout {
  let reveal: Double

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let width = proposal.width ?? 364
    let fit = ProposedViewSize(width: width, height: nil)
    let first = subviews[0].sizeThatFits(fit).height
    let last = subviews.count == 2 ? subviews[1].sizeThatFits(fit).height : first
    return CGSize(width: width, height: (first + (last - first) * reveal).rounded())
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for page in subviews {
      page.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: nil))
    }
  }
}

struct PageTransition {
  let from: Double
  let to: Double

  func progress(after seconds: TimeInterval) -> Double {
    let duration = 0.7 * abs(to - from)
    guard duration > 0, seconds < duration else { return to }
    let t = max(0, seconds / duration)
    return from + (to - from) * t * t * (3 - 2 * t)
  }
}
