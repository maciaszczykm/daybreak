// The moon sets behind the horizon as the sun rises. The header uses the same template.
import AppKit

func menuBarFrame(daylight: CGFloat) -> NSImage {
  let strokeWidth: CGFloat = 1.15
  let t = min(1, max(0, daylight))
  let image = NSImage(size: NSSize(width: 22, height: 22), flipped: false) { _ in
    // Lift by 0.5 pt so the sun/moon and horizon sit centered in the 22 pt menu bar slot.
    NSGraphicsContext.current?.cgContext.translateBy(x: 0, y: 0.5)
    NSColor.black.setStroke()
    let path = NSBezierPath()
    path.lineWidth = strokeWidth
    path.lineCapStyle = .round
    path.move(to: .init(x: 2, y: 6))
    path.line(to: .init(x: 20, y: 6))
    path.move(to: .init(x: 6, y: 3))
    path.line(to: .init(x: 16, y: 3))
    path.stroke()
    NSBezierPath(rect: NSRect(x: 0, y: 6, width: 22, height: 16)).addClip()
    if t < 0.6 {
      NSGraphicsContext.saveGraphicsState()
      let y = 8.5 - 17 * t
      let mask = NSBezierPath(rect: NSRect(x: 0, y: 0, width: 22, height: 22))
      mask.appendOval(in: NSRect(x: 8, y: y + 2, width: 10.5, height: 10.5))
      mask.windingRule = .evenOdd
      mask.addClip()
      NSColor.black.setFill()
      NSBezierPath(ovalIn: NSRect(x: 5, y: y, width: 11, height: 11)).fill()
      NSGraphicsContext.restoreGraphicsState()
    }
    let sun = NSBezierPath(ovalIn: NSRect(x: 6, y: 10 * t - 8, width: 10, height: 10))
    sun.lineWidth = strokeWidth
    sun.stroke()
    if t > 0 {
      NSColor.black.withAlphaComponent(t).setStroke()
      let rays = NSBezierPath()
      rays.lineWidth = strokeWidth
      rays.lineCapStyle = .round
      for i in 1...3 {
        let a = CGFloat(i) * CGFloat.pi / 4
        func point(_ r: CGFloat) -> NSPoint { NSPoint(x: 11 + r * cos(a), y: 9 + r * sin(a)) }
        rays.move(to: point(6))
        rays.line(to: point(6 + 2.5 * t))
      }
      rays.stroke()
    }
    return true
  }
  image.isTemplate = true
  image.accessibilityDescription = tr(t > 0.5 ? "Daybreak, keeping the Mac awake" : "Daybreak, off")
  return image
}
