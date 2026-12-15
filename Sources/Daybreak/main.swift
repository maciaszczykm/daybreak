// Menu bar app that keeps the Mac from going to sleep while it is turned on, and its display
// too if asked. It holds one of macOS's own power assertions, the same thing `caffeinate` does,
// so nothing is changed in the system: when Daybreak lets go or quits, the Mac sleeps as before.
// `daybreak on|off|toggle|status` does the same from a terminal.

import AppKit

// The same binary is the `daybreak` command and has a few checks for the terminal. Each of
// these leaves if the arguments were for it, and returns if not.
runCommandLine()
runDebugCommands()

let delegate = Keeper()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.accessory)
NSApp.run()
