// The settings, shown as a compact pane in place of the main controls.

import SwiftUI

struct SettingsView: View {
  let settings: PanelSettings
  let actions: PanelActions
  let state: PanelState
  @Environment(\.colorScheme) private var scheme

  private func section(_ title: String, first: Bool = false) -> some View {
    Text(tr(title)).font(.system(size: 12, weight: .semibold))
      .foregroundStyle(Theme.forScheme(scheme).accent)
      .padding(.leading, 8).padding(.top, first ? 2 : 10)
      .accessibilityAddTraits(.isHeader)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 1) {
      BackButton(title: tr("Settings"), action: actions.showSettings)
        .panelHeader().padding(.bottom, 4)

      section("General", first: true)
      ToggleLine(
        icon: "power", title: tr("Open at login"), on: settings.login, action: actions.toggleLogin)
      dropdown(
        "sunrise", tr("When opened"), hint: tr("Choose whether Daybreak starts active"), id: "opening")
      dropdown("globe", tr("Language"), id: "language")

      section("Keeping awake")
      ToggleLine(
        icon: "keyboard", title: tr("Shortcut"), keys: shortcutKeys,
        hint: tr("Toggle keeping awake from any app"), on: settings.shortcut, action: actions.toggleShortcut)

      ToggleLine(
        icon: "display", title: tr("Keep display on"),
        hint: tr("When off, the display can sleep while Mac stays awake"),
        on: state.display, action: actions.toggleDisplay
      )

      section("Session duration")
      ToggleLine(icon: "timer", title: tr("Show timer controls"), on: state.controls) {
        actions.toggleOption(.controls)
      }
      ToggleLine(
        icon: "menubar.rectangle", title: tr("Show time in menu bar"), disabled: !state.controls, on: state.count
      ) {
        actions.toggleOption(.count)
      }
      ToggleLine(
        icon: "clock", title: tr("Show seconds in panel"), disabled: !state.controls, on: state.seconds
      ) {
        actions.toggleOption(.seconds)
      }
    }
    .overlayPreferenceValue(DropdownAnchor.self) { anchor in
      if let anchor, let open = settings.dropdown {
        GeometryReader { space in
          let button = space[anchor]
          let items = choices(open)
          let menuHeight = CGFloat(items.count) * DropdownMenu.itemHeight + 2 * DropdownMenu.inset
          let belowY = button.maxY + 4
          let aboveY = button.minY - 4 - menuHeight
          let y = belowY + menuHeight <= space.size.height ? belowY : max(0, aboveY)
          ZStack(alignment: .topTrailing) {
            // A click anywhere else in the settings puts the menu away.
            Color.clear.contentShape(Rectangle()).onTapGesture { actions.openDropdown(nil) }
            DropdownMenu(choices: items, width: button.width) { actions.openDropdown(nil) }
              .offset(x: button.maxX - space.size.width, y: y)
          }
        }
      }
    }
  }

  /// What a dropdown offers, by its id.
  private func choices(_ id: String) -> [DropdownChoice] {
    if id == "opening" {
      let openings: [(Opening, String)] = [(.asLeft, tr("As before")), (.on, tr("On")), (.off, tr("Off"))]
      return openings.map { opening, label in
        DropdownChoice(label: label, on: settings.opening == opening) { actions.setWhenOpened(opening) }
      }
    }
    // Each language is named in itself, so that either can be found from the other.
    return [(nil, tr("Auto")), ("en", "English"), ("pl", "Polski")].map { language, label in
      DropdownChoice(label: label, on: settings.language == language) { actions.setLanguage(language) }
    }
  }

  /// A setting's line with the choice picked, which opens a menu of the others.
  private func dropdown(_ icon: String, _ title: String, hint: String? = nil, id: String) -> some View {
    let open = settings.dropdown == id
    return DropdownRow(
      icon: icon, title: title, value: choices(id).first(where: \.on)?.label ?? "", hint: hint, open: open
    ) {
      actions.openDropdown(open ? nil : id)
    }
  }
}
