// The panel's small parts: buttons, switches, a setting's line, a dropdown and its menu.

import AppKit
import SwiftUI

/// A switch in the theme’s accent colour. It only shows: the line it stands on is the button.
struct Switch: View {
  let on: Bool

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    let track = on ? theme.switchLitTrack : theme.switchOffTrack
    let thumb = on ? theme.switchLitThumb : theme.switchOffThumb
    Capsule().fill(track).frame(width: 30, height: 17)
      .overlay(
        Capsule().strokeBorder(theme.isLight ? theme.text.opacity(0.12) : theme.accent.opacity(0.16), lineWidth: 0.5)
      )
      .overlay(alignment: on ? .trailing : .leading) {
        Circle().fill(thumb).frame(width: 13, height: 13)
          .shadow(color: Color.black.opacity(theme.isLight ? 0.18 : 0.25), radius: 1.2, y: 0.8)
          .padding(2)
      }
      .animation(turning, value: on)
  }
}

/// A setting's icon and name, with the keys it stands for, if any, written as key caps.
struct SettingLabel: View {
  let icon: String
  let title: String
  var keys: [String] = []
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    HStack(spacing: 8) {
      Image(systemName: icon).font(.system(size: 13.5, weight: .regular)).foregroundStyle(theme.accent.opacity(0.9))
        .frame(width: 20, height: 20)
      Text(title).font(.system(size: 13)).foregroundStyle(theme.text).lineLimit(1)
      if !keys.isEmpty {
        HStack(spacing: 3) {
          ForEach(keys, id: \.self) { key in
            Text(key).font(.system(size: 10.5, weight: .medium)).foregroundStyle(theme.key)
              .frame(minWidth: 18, minHeight: 18)
              .background(theme.surface, in: RoundedRectangle(cornerRadius: 5))
              .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(theme.surfaceBorder, lineWidth: 0.5))
          }
        }
      }
    }
  }
}

/// A setting's line and a switch. The whole line is clickable unless disabled, with no full-row hover box.
struct ToggleLine: View {
  let icon: String
  let title: String
  var keys: [String] = []
  var hint: String? = nil
  var disabled: Bool = false
  let on: Bool
  let action: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    Button(action: action) {
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 8) {
          SettingLabel(icon: icon, title: title, keys: keys)
          Spacer(minLength: 0)
          Switch(on: on)
        }
        .frame(height: 22)
        if let hint {
          Text(hint)
            .font(.system(size: 10.5))
            .foregroundStyle(theme.muted)
            .lineLimit(1)
            .padding(.leading, 28)
        }
      }
      .padding(.horizontal, 8).padding(.vertical, 4)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(disabled)
    .opacity(disabled ? 0.45 : 1)
    .accessibilityValue(tr(on ? "On" : "Off"))
  }
}

/// A setting's line with a slim pill dropdown trigger.
struct DropdownRow: View {
  let icon: String
  let title: String
  let value: String
  var hint: String? = nil
  let open: Bool
  let action: () -> Void
  @ViewState private var hovered = false
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    VStack(alignment: .leading, spacing: 3) {
      HStack(spacing: 8) {
        SettingLabel(icon: icon, title: title)
        Spacer(minLength: 0)
        Button(action: action) {
          HStack(spacing: 5) {
            Text(value).font(.system(size: 11.5, weight: .medium)).foregroundStyle(theme.accent)
            Image(systemName: "chevron.up.chevron.down").font(.system(size: 8.5, weight: .semibold))
              .foregroundStyle(theme.muted)
          }
          .padding(.horizontal, 8).frame(height: 22)
          .background(
            open ? theme.selected : (hovered ? theme.rowHover : theme.surface),
            in: RoundedRectangle(cornerRadius: 7)
          )
          .overlay(
            RoundedRectangle(cornerRadius: 7)
              .strokeBorder(open ? theme.accent.opacity(0.42) : theme.surfaceBorder, lineWidth: 0.5)
          )
          .contentShape(Rectangle())
          .anchorPreference(key: DropdownAnchor.self, value: .bounds) { open ? $0 : nil }
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
      }
      .frame(height: 22)
      if let hint {
        Text(hint)
          .font(.system(size: 10.5))
          .foregroundStyle(theme.muted)
          .lineLimit(1)
          .padding(.leading, 28)
      }
    }
    .padding(.horizontal, 8).padding(.vertical, 4)
  }
}

/// One of a dropdown's choices.
struct DropdownChoice {
  let label: String
  let on: Bool  // the one picked
  let choose: () -> Void
}

/// Where the open dropdown's button is, for its menu to be laid over it.
struct DropdownAnchor: PreferenceKey {
  static let defaultValue: Anchor<CGRect>? = nil
  static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// A dropdown's open menu, in the panel's colours: the choices, a tick by the one picked.
struct DropdownMenu: View {
  static let itemHeight: CGFloat = 24
  static let inset: CGFloat = 3

  let choices: [DropdownChoice]
  let width: CGFloat  // at least its button's
  let close: () -> Void
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    VStack(alignment: .leading, spacing: 0) {
      ForEach(choices.indices, id: \.self) { index in
        DropdownItem(choice: choices[index]) {
          close()
          choices[index].choose()
        }
      }
    }
    .padding(Self.inset)
    .frame(minWidth: max(width, 112))
    .fixedSize()
    .background(theme.menuBg, in: RoundedRectangle(cornerRadius: 9))
    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(theme.menuBorder, lineWidth: 0.75))
    .shadow(color: .black.opacity(theme.isLight ? 0.16 : 0.48), radius: 12, y: 4)
  }
}

/// One choice in a dropdown's menu, lit under the pointer.
struct DropdownItem: View {
  let choice: DropdownChoice
  let action: () -> Void
  @ViewState private var hovered = false
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    Button(action: action) {
      HStack(spacing: 6) {
        Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(theme.accent)
          .opacity(choice.on ? 1 : 0)
        Text(choice.label).font(.system(size: 12, weight: choice.on ? .medium : .regular))
          .foregroundStyle(choice.on ? theme.text : theme.key)
        Spacer(minLength: 0)
      }
      .padding(.leading, 8).padding(.trailing, 12).frame(height: DropdownMenu.itemHeight)
      .background(hovered ? theme.rowHover : Color.clear, in: RoundedRectangle(cornerRadius: 6))
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .onHover { hovered = $0 }
  }
}

/// The highlight covers the same area as the click target, including transparent padding.
struct ButtonHighlight: ViewModifier {
  let pressed: Bool
  let tint: Color
  let radius: CGFloat
  @ViewState private var hovered = false
  @Environment(\.isEnabled) private var enabled

  func body(content: Content) -> some View {
    content
      .overlay {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
          .fill(tint.opacity(enabled && pressed ? 0.22 : enabled && hovered ? 0.12 : 0))
          .allowsHitTesting(false)
      }
      .contentShape(Rectangle())
      .opacity(pressed ? 0.88 : 1)
      .onHover { hovered = $0 }
      .animation(panelMoves ? .easeOut(duration: 0.12) : nil, value: hovered)
  }
}

struct PanelButton: ButtonStyle {
  var tint: Color = .primary
  var radius: CGFloat = 10
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.modifier(ButtonHighlight(pressed: configuration.isPressed, tint: tint, radius: radius))
  }
}

extension View {
  func panelHeader() -> some View {
    frame(height: 44).padding(.top, 5)
  }

  func panelTitle() -> some View {
    font(.system(size: 18, weight: .semibold, design: .serif)).tracking(-0.6)
  }
}

struct BackButton: View {
  let title: String
  let action: () -> Void
  @ViewState private var hovered = false
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let theme = Theme.forScheme(scheme)
    Button(action: action) {
      HStack(spacing: 2) {
        Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold))
          .foregroundStyle(theme.accent)
          .frame(width: 32, height: 32).background(hovered ? theme.selected : Color.clear, in: Circle())
        Text(title).panelTitle().foregroundStyle(theme.text)
      }
      .padding(.trailing, 6).frame(height: 44).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .onHover { hovered = $0 }
    .help(tr("Back")).accessibilityLabel(tr("Back")).accessibilityValue(title)
  }
}
