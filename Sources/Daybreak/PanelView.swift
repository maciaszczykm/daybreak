// Daybreak's panel. The landscape continues behind the controls even with the timer row hidden.
import SwiftUI

struct PanelView: View {
  var state: PanelState
  let actions: PanelActions
  var settings: PanelSettings?
  var pageProgress: Double?
  private var reveal: Double { pageProgress ?? (settings == nil && !state.custom ? 0 : 1) }
  @ViewState private var lastProgress: Double? = nil

  private var scheme: ColorScheme { state.awake ? .light : .dark }
  private var phase: Double { state.samplePhase ?? (state.awake ? 1 : 0) }
  private var progress: Double? { state.session?.elapsed(at: state.now) }
  private var ink: Color { phase < 0.46 ? .white : hex(0x301e21) }

  private var highlight: Color { phase < 0.46 ? hex(0xbcd6ff) : hex(0xffcf96) }

  var body: some View {
    PanelPages(reveal: reveal) {
      if reveal < 1 {
        home
          .offset(x: -16 * reveal)
          .opacity(max(0, 1 - reveal * 2.25))
          .allowsHitTesting(reveal < 0.2)
          .accessibilityHidden(reveal >= 0.2)
      }
      if settings != nil || state.custom {
        Group {
          if let settings {
            SettingsView(settings: settings, actions: actions, state: state)
              .padding(.horizontal, 14).padding(.bottom, 14)
          } else {
            TimerSheet(state: state, actions: actions)
              .padding(.horizontal, 18).padding(.bottom, 18)
          }
        }
        .offset(x: 18 * (1 - reveal))
        .opacity(max(0, (reveal - 0.31) / 0.69))
        .allowsHitTesting(reveal > 0.8)
        .accessibilityHidden(reveal <= 0.8)
      }
    }
    .background(alignment: .top) {
      ZStack(alignment: .top) {
        Theme.forScheme(scheme).quietSky.frame(height: 395)
        if reveal < 1 {
          ZStack(alignment: .top) {
            Landscape(day: phase, elapsed: state.awake ? progress : lastProgress)
              .animation(daylightTransition, value: phase)
            SkyLife(awake: state.awake).animation(panelMoves ? .easeInOut(duration: 0.7) : nil, value: state.awake)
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
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 0.7))
    .environment(\.colorScheme, scheme)
  }

  private var home: some View {
    VStack(spacing: 0) {
      HStack(spacing: 6) {
        Image(nsImage: menuBarFrame(daylight: phase)).accessibilityHidden(true)
        Text("Daybreak").panelTitle()
        Spacer()
        icon("gearshape", "Settings (⌘,)", actions.showSettings)
        icon("power", "Quit Daybreak", actions.quit)
      }
      .foregroundStyle(ink)
      .padding(.leading, 19).padding(.trailing, 12).panelHeader()
      status.frame(height: 240, alignment: .top)
      VStack(spacing: 10) {
        HStack(spacing: 8) {
          Button(action: actions.toggleAwake) {
            Text(tr(state.awake ? "End session" : "Keep awake"))
              .frame(maxWidth: .infinity)
          }.buttonStyle(SunButton(day: phase))
          if state.session != nil && state.controls {
            Button(action: actions.extend) { Label("15 min", systemImage: "plus").frame(width: 96) }
              .buttonStyle(SunButton(primary: false)).accessibilityLabel(tr("Extend by 15 minutes"))
          }
        }
        if state.controls { presets }
      }.padding(.horizontal, 18).padding(.bottom, 18).environment(\.colorScheme, .dark)
    }
    .onChange(of: progress, initial: true) { _, value in if state.awake { lastProgress = value } }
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
      state.awake ? Color.black.opacity(0.23) : highlight.opacity(0.08), in: RoundedRectangle(cornerRadius: 12)
    )
    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(highlight.opacity(0.14)))
  }
}

struct SunButton: ButtonStyle {
  var primary = true
  var day: Double = 1

  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: 15, weight: .semibold))
      .frame(height: 44)
      .modifier(ButtonDaylight(primary: primary, day: day))
      .animation(daylightTransition, value: day)
      .modifier(ButtonHighlight(pressed: configuration.isPressed, tint: .white, radius: 15))
  }
}

private struct ButtonDaylight: ViewModifier, Animatable {
  let primary: Bool
  var day: Double
  var animatableData: Double {
    get { day }
    set { day = newValue }
  }

  func body(content: Content) -> some View {
    let amber = hex(0xffcf96)
    let fill = [hex(blend(0xeff5ff, 0xfff5e3, day)), hex(blend(0xbcd4ff, 0xffd69f, day))]
    content
      .foregroundStyle(primary ? hex(blend(0x182849, 0x392320, day)) : hex(0xffdfb9))
      .background(
        LinearGradient(
          colors: primary ? fill : [amber.opacity(0.17), amber.opacity(0.10)],
          startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 15)
      )
      .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(primary ? .white.opacity(0.25) : amber.opacity(0.3)))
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
      .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(tint.opacity(selected ? 0.28 : 0), lineWidth: 0.7))
      .modifier(ButtonHighlight(pressed: configuration.isPressed, tint: tint, radius: 9))
  }
}
