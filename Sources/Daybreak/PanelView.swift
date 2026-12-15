// Daybreak's panel. The landscape continues behind the controls even with the timer row hidden.
import AppKit
import SwiftUI

struct PanelView: View {
  var state: PanelState
  let actions: PanelActions
  var settings: PanelSettings?
  var pageProgress: Double?
  private var reveal: Double { pageProgress ?? (settings == nil ? 0 : 1) }
  @ViewState private var lastTimed: Double = 0
  @ViewState private var lastProgress: Double = 0
  @ViewState private var customText = "45m"
  @FocusState private var customFocused: Bool

  private var scheme: ColorScheme { state.awake ? .light : .dark }
  private var phase: Double { state.samplePhase ?? (state.awake ? 1 : 0) }
  private var progress: Double? { state.session?.elapsed(at: state.now) }
  private var ink: Color { phase < 0.46 ? .white : hex(0x301e21) }
  private var highlight: Color { phase < 0.46 ? hex(0xbcd6ff) : hex(0xffcf96) }

  private var activeCustomText: String { stillPanel ? state.customInput : customText }

  var body: some View {
    PanelPages(reveal: reveal) {
      if reveal < 1 {
        home
          .offset(x: -16 * reveal)
          .opacity(max(0, 1 - reveal * 2.25))
          .allowsHitTesting(reveal < 0.2)
          .accessibilityHidden(reveal >= 0.2)
      }
      if let settings {
        SettingsView(settings: settings, actions: actions, state: state)
          .padding(.horizontal, 12).padding(.bottom, 14)
          .offset(x: 18 * (1 - reveal))
          .opacity(max(0, (reveal - 0.31) / 0.69))
          .allowsHitTesting(reveal > 0.8)
          .accessibilityHidden(reveal <= 0.8)
      }
    }
    .background(alignment: .top) {
      ZStack(alignment: .top) {
        Theme.forScheme(scheme).quietSky.frame(height: 440)
        if reveal < 1 {
          let activeTimed = state.awake ? (progress == nil ? 0.0 : 1.0) : lastTimed
          let activeProgress = state.awake ? (progress ?? lastProgress) : lastProgress
          ZStack(alignment: .top) {
            Landscape(day: phase, timed: activeTimed, elapsed: activeProgress)
              .animation(daylightTransition, value: phase)
              .animation(panelMoves ? .easeInOut(duration: 0.75) : nil, value: activeTimed)
              .animation(panelMoves ? .easeInOut(duration: 0.75) : nil, value: activeProgress)
            SkyLife(awake: state.awake)
          }
          .scaleEffect(1 + 0.48 * reveal)
          .offset(x: -80 * reveal)
          .blur(radius: 16 * reveal)
          .opacity(1 - reveal)
        }
      }
    }
    .frame(width: 364).fixedSize(horizontal: false, vertical: true)
    .background(Theme.forScheme(scheme).menuBg)
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 0.75))
    .environment(\.colorScheme, scheme)
    .onChange(of: state.custom) { _, isCustom in
      if isCustom {
        customText = state.customInput
        DispatchQueue.main.async {
          customFocused = true
          // Collapse AppKit's automatic select-all so the caret sits cleanly at the end.
          DispatchQueue.main.async {
            if let editor = NSApp.keyWindow?.firstResponder as? NSTextView {
              let end = (editor.string as NSString).length
              editor.setSelectedRange(NSRange(location: end, length: 0))
            }
          }
        }
      } else {
        customFocused = false
      }
    }
  }

  private var home: some View {
    let parsed = state.custom ? CustomTime.parse(activeCustomText, from: state.now) : nil
    return VStack(spacing: 0) {
      HStack(spacing: 6) {
        Image(nsImage: menuBarFrame(daylight: phase)).accessibilityHidden(true)
        Text("Daybreak").panelTitle()
        Spacer()
        icon("gearshape", "Settings (⌘,)", actions.showSettings)
        icon("power", "Quit Daybreak", actions.quit)
      }
      .foregroundStyle(ink)
      .padding(.leading, 18).padding(.trailing, 10).panelHeader()
      status.frame(height: 242, alignment: .top)
      VStack(spacing: 10) {
        if state.custom {
          Button {
            commitCustom()
          } label: {
            Text(tr(state.awake ? "Update timer" : "Start session"))
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(SunButton(day: phase))
          .disabled(parsed == nil)
          .opacity(parsed == nil ? 0.5 : 1)
        } else {
          Button(action: actions.toggleAwake) {
            Text(tr(state.awake ? "End session" : "Keep awake"))
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(SunButton(day: phase))
        }
        if state.controls {
          if state.custom {
            customBar(parsed: parsed)
          } else {
            presets
          }
        }
      }.padding(.horizontal, 16).padding(.bottom, 16).environment(\.colorScheme, .dark)
    }
    .onChange(of: state.awake, initial: true) { _, awake in
      if awake {
        lastTimed = progress == nil ? 0 : 1
        if let progress { lastProgress = progress }
      }
    }
    .onChange(of: progress, initial: true) { _, value in
      if state.awake {
        lastTimed = value == nil ? 0 : 1
        if let value { lastProgress = value }
      }
    }
  }

  private func commitCustom() {
    guard let parsed = CustomTime.parse(customText, from: Date()) else { return }
    actions.setDeadline(parsed.deadline)
  }

  private var status: some View {
    VStack(spacing: 3) {
      if let session = state.session {
        Text(tr("Until") + " " + clock(session.end))
          .monospacedDigit()
          .lineLimit(1).minimumScaleFactor(0.85)
        Text(state.detail)
          .font(.system(size: 16, weight: .medium, design: .serif))
          .monospacedDigit().tracking(-0.25).foregroundStyle(ink.opacity(0.86))
      } else {
        Text(state.title)
          .shadow(color: .black.opacity(state.awake ? 0 : 0.35), radius: 3, y: 1)
      }
    }
    .font(.system(size: 28, weight: .medium, design: .serif)).tracking(-0.9)
    .foregroundStyle(ink).padding(.top, state.session == nil ? 31 : 6)
    .accessibilityElement(children: .combine)
  }

  private func icon(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol).font(.system(size: 16, weight: .medium)).frame(width: 34, height: 34).contentShape(
        Rectangle())
    }
    .buttonStyle(PanelButton(tint: phase < 0.46 ? highlight : hex(0x964420), radius: 17)).help(tr(label))
    .accessibilityLabel(tr(label))
  }

  private var presets: some View {
    HStack(spacing: 3) {
      ForEach(AwakeDuration.allCases, id: \.self) { value in
        let picked = state.awake && (state.session == nil ? value == .forever : state.session?.preset == value)
        Button {
          actions.selectDuration(value)
        } label: {
          if value == .forever {
            Image(systemName: "infinity").font(.system(size: 15, weight: .medium))
          } else {
            Text(value.label).font(.system(size: 12, weight: picked ? .semibold : .medium))
          }
        }.buttonStyle(PresetButton(tint: highlight, selected: picked))
          .accessibilityLabel(value == .forever ? tr("Keep awake") : value.label)
          .accessibilityAddTraits(picked ? .isSelected : [])
      }
      Button(action: actions.showCustom) { Image(systemName: "timer").font(.system(size: 14, weight: .medium)) }
        .buttonStyle(PresetButton(tint: highlight, selected: state.session != nil && state.session?.preset == nil))
        .help(tr("Custom timer")).accessibilityLabel(tr("Custom timer"))
    }
    .padding(3).background(
      state.awake ? Color.black.opacity(0.24) : highlight.opacity(0.08), in: RoundedRectangle(cornerRadius: 12)
    )
    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(highlight.opacity(0.16), lineWidth: 0.75))
  }

  private func customBar(parsed: ParsedCustomTime?) -> some View {
    let text = activeCustomText
    let hasError = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsed == nil
    return HStack(spacing: 7) {
      Image(systemName: "timer")
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(highlight)
      Group {
        if stillPanel {
          Text(text.isEmpty ? "45m, 1h 30m, 18:30" : text)
            .foregroundStyle(text.isEmpty ? Color.white.opacity(0.38) : .white)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
          TextField("45m, 1h 30m, 18:30", text: $customText)
            .textFieldStyle(.plain)
            .focused($customFocused)
            .foregroundStyle(.white)
            .onSubmit { commitCustom() }
        }
      }
      .font(.system(size: 13, weight: .medium))
      .monospacedDigit()

      if let parsed {
        Text(parsed.preview(from: state.now))
          .font(.system(size: 11, weight: .medium))
          .monospacedDigit()
          .foregroundStyle(highlight.opacity(0.9))
          .lineLimit(1)
          .fixedSize()
      } else if hasError {
        Text(tr("Try 45m or 18:30"))
          .font(.system(size: 11, weight: .medium))
          .foregroundStyle(hex(0xff9a92).opacity(0.9))
          .lineLimit(1)
          .fixedSize()
      }

      Button(action: actions.showCustom) {
        Image(systemName: "xmark")
          .font(.system(size: 10.5, weight: .semibold))
          .foregroundStyle(highlight.opacity(0.75))
          .frame(width: 22, height: 22)
          .contentShape(Rectangle())
      }
      .buttonStyle(PanelButton(tint: highlight, radius: 7))
      .help(tr("Close custom timer"))
      .accessibilityLabel(tr("Close custom timer"))
    }
    .padding(.leading, 10).padding(.trailing, 6)
    .frame(height: 34)
    .background(
      state.awake ? Color.black.opacity(0.30) : highlight.opacity(0.10),
      in: RoundedRectangle(cornerRadius: 12)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 12)
        .strokeBorder(hasError ? hex(0xff786e).opacity(0.55) : highlight.opacity(0.24), lineWidth: 0.75)
    )
  }
}

struct SunButton: ButtonStyle {
  var day: Double = 1

  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: 15, weight: .semibold))
      .frame(height: 44)
      .modifier(ButtonDaylight(day: day))
      .animation(daylightTransition, value: day)
      .modifier(ButtonHighlight(pressed: configuration.isPressed, tint: .white, radius: 14))
  }
}

private struct ButtonDaylight: ViewModifier, Animatable {
  var day: Double
  var animatableData: Double {
    get { day }
    set { day = newValue }
  }

  func body(content: Content) -> some View {
    let fill = [hex(blend(0xeff5ff, 0xfff5e3, day)), hex(blend(0xbcd4ff, 0xffd69f, day))]
    content
      .foregroundStyle(hex(blend(0x182849, 0x392320, day)))
      .background(
        LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom),
        in: RoundedRectangle(cornerRadius: 14)
      )
      .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.30), lineWidth: 0.75))
  }
}

struct PresetButton: ButtonStyle {
  let tint: Color
  let selected: Bool
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.foregroundStyle(selected ? tint : .white).frame(maxWidth: .infinity).frame(height: 28)
      .background(
        tint.opacity(selected ? 0.16 : 0), in: RoundedRectangle(cornerRadius: 9)
      )
      .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(tint.opacity(selected ? 0.28 : 0), lineWidth: 0.75))
      .modifier(ButtonHighlight(pressed: configuration.isPressed, tint: tint, radius: 9))
  }
}
