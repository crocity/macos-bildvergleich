// Paket 2 (11.12.2026, Cloud-OS docs/macos-abweichungen-paket2-2026-12-11.md): Zustand der Bedienungshilfen-Schalter
// und der Akzentfarbe, wie ein frisch gestartetes Programm sie sieht. Nur lesen.
import AppKit
let w = NSWorkspace.shared
let a = NSColor.controlAccentColor.usingColorSpace(.sRGB)!
print("increaseContrast=\(w.accessibilityDisplayShouldIncreaseContrast) reduceTransparency=\(w.accessibilityDisplayShouldReduceTransparency) controlAccent=\(Int((a.redComponent*255).rounded())),\(Int((a.greenComponent*255).rounded())),\(Int((a.blueComponent*255).rounded()))")
