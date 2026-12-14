// The interface's language and its Polish text.

import AppKit

/// The language picked in the settings: "en", "pl", or nil to follow the Mac.
let languageKey = "Language"

var pickedLanguage: String? {
  let picked = settings.string(forKey: languageKey)
  return ["en", "pl"].contains(picked ?? "") ? picked : nil
}

/// The interface's language: the one picked in the settings, else Polish where the Mac's
/// languages, or the language chosen for Daybreak in System Settings, put it before English.
/// `--lang pl|en` decides it for a snapshot.
func currentLanguage() -> String {
  if let flag = CommandLine.arguments.firstIndex(of: "--lang"), CommandLine.arguments.count > flag + 1 {
    return CommandLine.arguments[flag + 1] == "pl" ? "pl" : "en"
  }
  return pickedLanguage ?? Bundle.preferredLocalizations(from: ["en", "pl"]).first ?? "en"
}

/// Whether the interface is in Polish. Set again when the language is changed in the settings.
var polish = currentLanguage() == "pl"

/// The interface's text in Polish, by its English text. The command line stays in English.
let polishText: [String: String] = [
  "Your Mac stays awake": "Mac nie zasypia",
  "Your Mac can sleep": "Mac usypia jak zwykle",
  "Keep awake": "Nie usypiaj",
  "End session": "Zakończ sesję",
  "Off": "Wyłączona",
  "Until": "Do",
  "Tomorrow": "Jutro",
  "Custom timer": "Ustaw czas sesji",
  "Extend by 15 minutes": "Przedłuż o 15 minut",
  "Back": "Wróć",
  "Duration": "Czas trwania",
  "End time": "Godzina końca",
  "Minutes": "Minuty",
  "Enter a whole number from 1 to 1,440.": "Wpisz liczbę całkowitą od 1 do 1440.",
  "Update timer": "Zmień czas sesji",
  "Start session": "Rozpocznij sesję",
  "Show time in menu bar": "Pokazuj czas na pasku menu",
  "Show timer controls": "Pokaż opcje czasu",
  "Show seconds in the panel": "Pokazuj sekundy w panelu",
  "Closing the lid still puts a MacBook to sleep.": "Zamknięcie pokrywy nadal usypia MacBooka.",
  "Keep display on": "Pozostaw ekran włączony",
  "Off: the display may sleep and lock while the Mac stays awake":
    "Wyłączone: ekran może się wygasić i zablokować, a Mac dalej nie zasypia",
  "Settings": "Ustawienia",
  "Language": "Język",
  "Auto": "Auto",
  "Open at login": "Otwieraj po zalogowaniu",
  "When opened": "Po otwarciu",
  "Whether Daybreak is on when it opens": "Czy Daybreak po otwarciu jest włączona",
  "As before": "Bez zmian",
  "On": "Włączona",
  "Shortcut": "Skrót",
  "Turns keeping awake on or off from any app": "Włącza lub wyłącza czuwanie z każdej aplikacji",
  "Another app may be using it.": "Być może używa go inna aplikacja.",
  "The Mac could not be kept awake.": "Nie udało się powstrzymać Maca przed uśpieniem.",
  "macOS refused the request.": "macOS odrzucił prośbę.",
  "Settings (⌘,)": "Ustawienia (⌘,)",
  "Close Settings": "Zamknij ustawienia",
  "Quit Daybreak": "Zamknij Daybreak",
  "Daybreak, keeping the Mac awake": "Daybreak, Mac nie zasypia",
  "Daybreak, off": "Daybreak, wyłączona",
]

/// `english` in the interface's language.
func tr(_ english: String) -> String { polish ? polishText[english] ?? english : english }
