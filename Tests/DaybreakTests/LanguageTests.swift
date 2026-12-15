import Foundation
import Testing

@testable import Daybreak

/// These set the interface's language, which is one value for the whole process, so they run
/// one after another. Nothing outside this suite may depend on the language.
@Suite(.serialized) struct LanguageTests {
  func inLanguage(polish wanted: Bool, _ body: () -> Void) {
    let before = polish
    polish = wanted
    defer { polish = before }
    body()
  }

  @Test func textIsLookedUpByItsEnglish() {
    inLanguage(polish: false) { #expect(tr("Settings") == "Settings") }
    inLanguage(polish: true) { #expect(tr("Settings") == "Ustawienia") }
  }

  @Test func textWithNoTranslationStaysEnglish() {
    inLanguage(polish: true) { #expect(tr("Not in the table") == "Not in the table") }
  }

  @Test func everyTranslationSaysSomething() {
    for (english, polishText) in polishText {
      #expect(!polishText.trimmingCharacters(in: .whitespaces).isEmpty, "\(english) has an empty translation")
    }
  }

  @Test func settingsHeadings() {
    inLanguage(polish: true) {
      #expect(tr("General") == "Ogólne")
      #expect(tr("Keeping awake") == "Czuwanie")
      #expect(tr("Session duration") == "Czas sesji")
    }
  }

  @Test func keepAwakeLabel() {
    inLanguage(polish: true) {
      #expect(tr("Keep awake") == "Nie usypiaj")
    }
  }

  @Test func sessionTextAndStatusItem() {
    for pl in [false, true] {
      inLanguage(polish: pl) {
        for display in [false, true] {
          #expect(PanelState(awake: true, display: display).title == (pl ? "Mac nie zasypia" : "Your Mac stays awake"))
          #expect(
            PanelState(awake: false, display: display).title == (pl ? "Mac usypia jak zwykle" : "Your Mac can sleep"))
        }
        #expect(menuBarFrame(daylight: 0).accessibilityDescription == (pl ? "Daybreak, wyłączona" : "Daybreak, off"))
        #expect(
          menuBarFrame(daylight: 1).accessibilityDescription
            == (pl ? "Daybreak, Mac nie zasypia" : "Daybreak, keeping the Mac awake"))
        #expect(formatRemaining(3601) == (pl ? "Jeszcze 1 godz. 1 min" : "1 hr 1 min left"))
        #expect(formatRemaining(59) == (pl ? "Jeszcze 59 s" : "59 s left"))
        #expect(formatRemaining(60) == (pl ? "Jeszcze 1 min" : "1 min left"))
        #expect(formatRemaining(3661, seconds: true) == (pl ? "Jeszcze 1:01:01" : "1:01:01 left"))
        #expect(formatRemaining(90, seconds: true) == (pl ? "Jeszcze 01:30" : "01:30 left"))
        let start = Calendar.current.startOfDay(for: Date())
        let next = Calendar.current.date(byAdding: .day, value: 1, to: start)!
        #expect(dayPrefix(next, now: start) == (pl ? "Jutro · " : "Tomorrow · "))
        #expect(dayPrefix(start, now: start) == "")
        #expect(AwakeDuration.hour1.label == "1h")
        #expect(tr("Show timer controls") == (pl ? "Pokazuj opcje czasu" : "Show timer controls"))
      }
    }
  }
}
