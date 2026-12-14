// The settings, shown as a compact pane in place of the main controls.

import SwiftUI

struct SettingsView: View {
  let settings: PanelSettings
  let actions: PanelActions
  let state: PanelState

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      BackButton(title: tr("Settings"), action: actions.showSettings)
        .panelHeader().padding(.bottom, 6)

      ToggleLine(
        icon: "power", title: tr("Open at login"), on: settings.login, action: actions.toggleLogin)
      dropdown(
        "sunrise", tr("When opened"), note: tr("Whether Daybreak is on when it opens"), id: "opening")
      ToggleLine(
        icon: "keyboard", title: tr("Shortcut"), keys: shortcutKeys,
        note: tr("Turns keeping awake on or off from any app"), on: settings.shortcut, action: actions.toggleShortcut)

      ToggleLine(
        icon: "display", title: tr("Keep display on"),
        note: tr("Off: the display may sleep and lock while the Mac stays awake"),
        on: state.display, action: actions.toggleDisplay
      )
      ToggleLine(icon: "timer", title: tr("Show timer controls"), on: state.controls) {
        actions.toggleOption(.controls)
      }
      ToggleLine(icon: "menubar.rectangle", title: tr("Show time in menu bar"), on: state.count) {
        actions.toggleOption(.count)
      }
      ToggleLine(icon: "clock", title: tr("Show seconds in the panel"), on: state.seconds) {
        actions.toggleOption(.seconds)
      }

      dropdown("globe", tr("Language"), id: "language")

    }
    .overlayPreferenceValue(DropdownAnchor.self) { anchor in
      if let anchor, let open = settings.dropdown {
        GeometryReader { space in
          let button = space[anchor]
          let items = choices(open)
          let picked = CGFloat(items.firstIndex(where: \.on) ?? 0)
          let menuHeight = CGFloat(items.count) * DropdownMenu.itemHeight + 2 * DropdownMenu.inset
          let idealY = button.minY - DropdownMenu.inset - picked * DropdownMenu.itemHeight
          let clampedY = min(max(idealY, 0), max(0, space.size.height - menuHeight))
          ZStack(alignment: .topTrailing) {
            // A click anywhere else in the settings puts the menu away.
            Color.clear.contentShape(Rectangle()).onTapGesture { actions.openDropdown(nil) }
            // The menu lies over its button with the picked choice where the button's text is.
            DropdownMenu(choices: items, width: button.width) { actions.openDropdown(nil) }
              .offset(x: button.maxX - space.size.width, y: clampedY)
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
  private func dropdown(_ icon: String, _ title: String, note: String? = nil, id: String) -> some View {
    let open = settings.dropdown == id
    return DropdownRow(
      icon: icon, title: title, value: choices(id).first(where: \.on)?.label ?? "", note: note, open: open
    ) {
      actions.openDropdown(open ? nil : id)
    }
  }
}
