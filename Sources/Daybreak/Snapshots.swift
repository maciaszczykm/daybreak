// Checks from a terminal: pictures of what the app draws.

import AppKit
import SwiftUI

/// Says on standard error that a picture could not be written, and stops with a failure.
func failToWrite(_ path: String, _ error: Error) -> Never {
  FileHandle.standardError.write(Data("daybreak: could not write \(path): \(error.localizedDescription)\n".utf8))
  exit(1)
}

func writePNG(_ bitmap: NSBitmapImageRep, to path: String) {
  do {
    guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
    try png.write(to: URL(fileURLWithPath: path))
  } catch {
    failToWrite(path, error)
  }
}

/// A canvas of `size` points at four pixels a point, to draw into until `draw` returns.
func drawing(_ size: NSSize, _ draw: () -> Void) -> NSBitmapImageRep {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 4, pixelsHigh: Int(size.height) * 4, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  bitmap.size = size
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  draw()
  NSGraphicsContext.restoreGraphicsState()
  return bitmap
}

/// Runs `--snapshot` or `--snapshot-label` if asked for: ways to check what the app draws from
/// a terminal, since its panel cannot be opened from one.
func runDebugCommands() {
  let arguments = CommandLine.arguments

  // `--snapshot <file.png> [--sample] [--off] [--no-display] [--settings [--dropdown opening|language]] [--dark]
  // [--lang pl|en]` renders the panel to an image, for checking its look without opening it.
  if let flag = arguments.firstIndex(of: "--snapshot"), arguments.count > flag + 1 {
    MainActor.assumeIsolated {
      let dark = arguments.contains("--dark")
      // --sample is for a picture that can be published: Daybreak turned on, and the settings as
      // they come, whatever this Mac's are.
      let sample = arguments.contains("--sample")
      var state = sample ? PanelState(awake: true, display: true) : PanelState()
      state.custom = arguments.contains("--custom")
      if let at = arguments.firstIndex(of: "--custom-input"), arguments.count > at + 1 {
        state.customInput = arguments[at + 1]
      }
      let wantsControls =
        arguments.contains("--controls") || state.custom || arguments.contains("--duration")
      state.controls =
        (wantsControls || (!sample && TimerOption.controls.enabled())) && !arguments.contains("--compact")
      if !sample {
        state.count = TimerOption.count.enabled()
        state.seconds = TimerOption.seconds.enabled()
        if state.awake { state.session = Session.restore(settings.object(forKey: Session.key), at: state.now) }
      }
      if sample { state.now = Calendar.current.date(bySettingHour: 16, minute: 48, second: 0, of: Date())! }
      if let i = arguments.firstIndex(of: "--phase"), arguments.count > i + 1, let phase = Double(arguments[i + 1]),
        (0...1).contains(phase)
      {
        state.samplePhase = phase
      }
      // --on and --off show it turned on or off; --no-display, with the display left to sleep.
      if arguments.contains("--on") { state.awake = true }
      if arguments.contains("--off") {
        state.awake = false
        state.session = nil
      }
      if arguments.contains("--no-display") { state.display = false }
      // --duration 30m|1h|2h shows a timed awake session partway through.
      if let at = arguments.firstIndex(of: "--duration"), arguments.count > at + 1,
        let duration = AwakeDuration(rawValue: arguments[at + 1]), let total = duration.seconds
      {
        let now = state.now
        if state.awake {
          state.session = Session(
            start: now.addingTimeInterval(-total * 0.3), end: now.addingTimeInterval(total * 0.7), preset: duration)
        }
      }
      // --dropdown opening or language opens that setting's menu, with --settings.
      var snapshotDropdown: String?
      if let at = arguments.firstIndex(of: "--dropdown"), arguments.count > at + 1 {
        snapshotDropdown = arguments[at + 1]
      }
      stillPanel = true  // a picture shows the panel at rest
      let renderer = ImageRenderer(
        content: PanelView(
          state: state, actions: PanelActions(),
          settings: !arguments.contains("--settings")
            ? nil
            : sample
              ? PanelSettings(
                login: true, shortcut: false, opening: .off, language: nil,
                dropdown: snapshotDropdown)
              : PanelSettings(dropdown: snapshotDropdown)
        )
        .padding(16).background(sample ? Color.clear : Color(white: dark ? 0.08 : 0.55)))
      renderer.scale = 2
      guard let image = renderer.nsImage, let tiff = image.tiffRepresentation,
        let bitmap = NSBitmapImageRep(data: tiff)
      else { exit(1) }
      writePNG(bitmap, to: arguments[flag + 1])
    }
    exit(0)
  }

  // `--snapshot-label <file.png> [--sample]` renders the menu bar item at night, by day, and every frame
  // in between, to check them. With --sample it draws a picture that can be published instead:
  // the item on and off, as it looks on a light menu bar and on a dark one.
  if let flag = arguments.firstIndex(of: "--snapshot-label"), arguments.count > flag + 1 {
    if arguments.contains("--sample") {
      writeSampleLabel(to: arguments[flag + 1])
      exit(0)
    }
    let items = stride(from: 0.0, through: 1.0, by: 0.125).map { menuBarFrame(daylight: $0) }
    let rowHeight: CGFloat = 24
    let size = NSSize(width: 40, height: CGFloat(items.count) * rowHeight)
    let bitmap = drawing(size) {
      NSColor(white: 0.9, alpha: 1).setFill()
      NSRect(origin: .zero, size: size).fill()
      for (index, item) in items.enumerated() {
        let y = CGFloat(items.count - 1 - index) * rowHeight + (rowHeight - item.size.height) / 2
        item.draw(in: NSRect(origin: NSPoint(x: 10, y: y), size: item.size))
      }
    }
    writePNG(bitmap, to: arguments[flag + 1])
    exit(0)
  }
}

/// Writes the menu bar item's publishable picture: two strips of menu bar, a light one and a dark
/// one, each with the item while Daybreak is on and while it is off.
func writeSampleLabel(to path: String) {
  let items = [menuBarFrame(daylight: 1), menuBarFrame(daylight: 0)]
  let barHeight: CGFloat = 28
  let padding: CGFloat = 14
  let between: CGFloat = 26
  let gap: CGFloat = 8
  let width = 2 * padding + items.map(\.size.width).reduce(0, +) + between * CGFloat(items.count - 1)
  let size = NSSize(width: width, height: 2 * barHeight + gap)
  let bitmap = drawing(size) {
    // The light bar on top, the dark one under it; the items are templates, so each takes its bar's ink.
    let bars = [(NSColor(white: 0.93, alpha: 1), NSColor.black), (NSColor(white: 0.14, alpha: 1), NSColor.white)]
    for (index, bar) in bars.enumerated() {
      let frame = NSRect(x: 0, y: CGFloat(bars.count - 1 - index) * (barHeight + gap), width: width, height: barHeight)
      bar.0.setFill()
      NSBezierPath(roundedRect: frame, xRadius: 8, yRadius: 8).fill()
      var x = padding
      for item in items {
        let inked = NSImage(size: item.size, flipped: false) { rect in
          item.draw(in: rect)
          bar.1.set()
          rect.fill(using: .sourceAtop)
          return true
        }
        inked.draw(in: NSRect(origin: NSPoint(x: x, y: frame.midY - item.size.height / 2), size: item.size))
        x += item.size.width + between
      }
    }
  }
  writePNG(bitmap, to: path)
}
