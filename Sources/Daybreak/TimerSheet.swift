import SwiftUI

struct TimerSheet: View {
  let state: PanelState
  let actions: PanelActions
  @Environment(\.colorScheme) private var scheme
  @ViewState private var minutes = "45"
  @ViewState private var until = false
  @ViewState private var time = Date().addingTimeInterval(3600)

  private var entry: CustomTime { until ? .until(time) : .minutes(minutes) }
  var body: some View {
    let theme = Theme.forScheme(scheme)
    VStack(spacing: 16) {
      HStack {
        BackButton(title: tr("Custom timer"), action: actions.showCustom)
        Spacer()
      }.padding(.leading, -4).panelHeader()
      HStack(spacing: 4) {
        ForEach([false, true], id: \.self) { choice in
          Button {
            until = choice
          } label: {
            Text(tr(choice ? "End time" : "Duration")).fontWeight(.medium)
              .frame(maxWidth: .infinity, minHeight: 34)
              .foregroundStyle(choice == until ? theme.accent : theme.text)
              .background(choice == until ? theme.selected : Color.clear, in: RoundedRectangle(cornerRadius: 10))
              .contentShape(Rectangle())
          }.buttonStyle(PanelButton(tint: theme.accent)).accessibilityAddTraits(choice == until ? .isSelected : [])
        }
      }.padding(4).background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
      Group {
        if until {
          DatePicker(tr("End time"), selection: $time, displayedComponents: .hourAndMinute).labelsHidden().controlSize(
            .large)
        } else {
          HStack {
            // ImageRenderer cannot render an AppKit field editor.
            Group {
              if stillPanel {
                Text(minutes)
              } else {
                TextField(tr("Minutes"), text: $minutes).multilineTextAlignment(.center).textFieldStyle(.plain)
              }
            }
            .font(.system(size: 30, weight: .medium)).monospacedDigit().frame(width: 150, height: 58)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 14))
            Text("min")
          }
        }
      }.frame(height: 58)
      TimelineView(.periodic(from: state.now, by: 1)) { tick in
        let now = stillPanel ? state.now : tick.date
        let end = entry.deadline(from: now)
        VStack(spacing: 16) {
          Text(
            end.map { dayPrefix($0, now: now) + tr("Until") + " " + clock($0) }
              ?? tr("Enter a whole number from 1 to 1,440.")
          ).foregroundStyle(.secondary)
          Button {
            if let end = entry.deadline(from: Date()) { actions.setDeadline(end) }
          } label: {
            Text(tr(state.awake ? "Update timer" : "Start session")).frame(maxWidth: .infinity)
          }.buttonStyle(SunButton(day: state.awake ? 1 : 0)).disabled(end == nil).opacity(end == nil ? 0.5 : 1)
            .keyboardShortcut(.defaultAction)
        }
      }
    }
  }
}
