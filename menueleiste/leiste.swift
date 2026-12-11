// Menüleisten-Erscheinungsbild am Leih-Mac lesen (11.12.2026, cloud-os-shell #25): ein eigenes Statussymbol fragt
// effectiveAppearance seiner Taste ab -- das ist die Erscheinung, die macOS der Menüleiste über dem jetzigen
// Hintergrundbild gibt (dunkle Leiste = weiße Schrift). Ausgabe: eine Zeile "<appearance> <dunkel 0|1>".
import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.title = "M"
RunLoop.main.run(until: Date().addingTimeInterval(2.0))
let a = item.button?.effectiveAppearance
let name = a?.name.rawValue ?? "?"
let dunkel = a?.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? 1 : 0
print("\(name) \(dunkel)")
