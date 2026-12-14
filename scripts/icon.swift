// Draws Daybreak's app icon and writes assets/AppIcon.icns.
// Usage: swift scripts/icon.swift [<preview.png>]

import AppKit

func color(_ hex: UInt32) -> NSColor {
  NSColor(
    srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255,
    alpha: 1)
}

/// The sunrise and overlapping ridges at each macOS icon resolution.
func drawIcon(pixels: Int) -> NSBitmapImageRep {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  defer { NSGraphicsContext.restoreGraphicsState() }

  // Everything below is laid out on a 1024 point canvas.
  let transform = NSAffineTransform()
  transform.scale(by: CGFloat(pixels) / 1024)
  transform.concat()

  let plate = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
  plate.addClip()
  NSGradient(colors: [color(0xffe9cf), color(0xff9958), color(0xad4442)])!.draw(in: plate, angle: -90)
  let sun = NSRect(x: 336, y: 409, width: 352, height: 352)
  NSGradient(starting: color(0xffed91), ending: color(0xffd24d).withAlphaComponent(0))!.draw(
    fromCenter: NSPoint(x: 512, y: 585), radius: 155, toCenter: NSPoint(x: 512, y: 585), radius: 416, options: [])
  NSGradient(starting: color(0xfffef3), ending: color(0xffeaa0))!.draw(in: NSBezierPath(ovalIn: sun), angle: -90)
  for (j, hue) in [UInt32(0xe98e56), 0xb9503b, 0x793738, 0x412433, 0x231e35].enumerated() {
    let ridge = NSBezierPath()
    ridge.move(to: NSPoint(x: 80, y: 80))
    for i in stride(from: 80, through: 944, by: 4) {
      let x = Double(i), layer = Double(j)
      let slope = abs(x - 505) * 0.27 + sin(x / 128 + layer * 2) * 52
      let height = 467 - layer * 71 + slope + cos(x / 46 + layer) * 9
      ridge.line(to: NSPoint(x: x, y: height))
    }
    ridge.line(to: NSPoint(x: 944, y: 80))
    ridge.close()
    color(hue).setFill()
    ridge.fill()
  }
  NSColor.white.withAlphaComponent(0.35).setStroke()
  plate.lineWidth = 7
  plate.stroke()
  return bitmap
}

func write(_ bitmap: NSBitmapImageRep, to url: URL) throws {
  try bitmap.representation(using: .png, properties: [:])!.write(to: url)
}

let assets = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
  .appendingPathComponent("assets")
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }
for points in [16, 32, 128, 256, 512] {
  try write(drawIcon(pixels: points), to: iconset.appendingPathComponent("icon_\(points)x\(points).png"))
  try write(drawIcon(pixels: points * 2), to: iconset.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", assets.appendingPathComponent("AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { exit(1) }

if CommandLine.arguments.count > 1 {
  try write(drawIcon(pixels: 512), to: URL(fileURLWithPath: CommandLine.arguments[1]))
}
