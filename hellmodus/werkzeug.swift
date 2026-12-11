// Hellmodus-Messung am Leih-Mac (11.12.2026, Cloud-OS docs/hellmodus-2026-12-11.md). Nur lesen, keine Geheimnisse.
//   werkzeug farben <datei.json>             NSColor-Semantikfarben je Erscheinungsbild (aqua/darkAqua) in sRGB
//   werkzeug bild <r> <g> <b> <datei.png>    einfarbiges Bild 1920x1080 (Schreibtischhintergrund mit bekannter Farbe)
//   werkzeug material <sekunden>             Fenster mit je einer Kachel pro NSVisualEffectView-Material (hinter dem Fenster)
import AppKit

let args = CommandLine.arguments

func rgba(_ c: NSColor) -> [String: Double] {
    guard let s = c.usingColorSpace(.sRGB) else { return ["fehler": 1] }
    return ["r": Double(s.redComponent * 255), "g": Double(s.greenComponent * 255), "b": Double(s.blueComponent * 255), "a": Double(s.alphaComponent)]
}

func farben(_ ziel: String) {
    let namen = ["labelColor", "secondaryLabelColor", "tertiaryLabelColor", "quaternaryLabelColor", "quinaryLabelColor",
                 "textColor", "placeholderTextColor", "selectedTextColor", "textBackgroundColor", "selectedTextBackgroundColor",
                 "keyboardFocusIndicatorColor", "unemphasizedSelectedTextColor", "unemphasizedSelectedTextBackgroundColor",
                 "linkColor", "separatorColor", "selectedContentBackgroundColor", "unemphasizedSelectedContentBackgroundColor",
                 "selectedMenuItemTextColor", "gridColor", "headerTextColor", "controlAccentColor", "controlColor",
                 "controlBackgroundColor", "controlTextColor", "disabledControlTextColor", "selectedControlColor",
                 "selectedControlTextColor", "alternateSelectedControlTextColor", "windowBackgroundColor", "windowFrameTextColor",
                 "underPageBackgroundColor", "findHighlightColor", "highlightColor", "shadowColor",
                 "systemFillColor", "secondarySystemFillColor", "tertiarySystemFillColor", "quaternarySystemFillColor", "quinarySystemFillColor",
                 "systemRedColor", "systemOrangeColor", "systemYellowColor", "systemGreenColor", "systemMintColor", "systemTealColor",
                 "systemCyanColor", "systemBlueColor", "systemIndigoColor", "systemPurpleColor", "systemPinkColor", "systemBrownColor",
                 "systemGrayColor"]
    var aus: [String: Any] = [:]
    for (art, name) in [("hell", NSAppearance.Name.aqua), ("dunkel", NSAppearance.Name.darkAqua),
                        ("hell-kontrast", NSAppearance.Name.accessibilityHighContrastAqua),
                        ("dunkel-kontrast", NSAppearance.Name.accessibilityHighContrastDarkAqua)] {
        var m: [String: Any] = [:]
        NSAppearance(named: name)!.performAsCurrentDrawingAppearance {
            for n in namen {
                let sel = NSSelectorFromString(n)
                guard NSColor.responds(to: sel), let c = NSColor.perform(sel)?.takeUnretainedValue() as? NSColor else { m[n] = "fehlt"; continue }
                m[n] = rgba(c)
            }
            m["alternatingContentBackgroundColors"] = NSColor.alternatingContentBackgroundColors.map(rgba)
        }
        aus[art] = m
    }
    aus["os"] = ProcessInfo.processInfo.operatingSystemVersionString
    let d = try! JSONSerialization.data(withJSONObject: aus, options: [.prettyPrinted, .sortedKeys])
    try! d.write(to: URL(fileURLWithPath: ziel))
}

func bild(_ r: Int, _ g: Int, _ b: Int, _ ziel: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1920, pixelsHigh: 1080, bitsPerSample: 8, samplesPerPixel: 3,
                               hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(srgbRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: 1920, height: 1080).fill()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ziel))
}

class Kachel: NSView {
    override func draw(_ r: NSRect) {}
}

func material(_ sekunden: Double) {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let liste: [(String, NSVisualEffectView.Material)] = [
        ("menu", .menu), ("popover", .popover), ("hudWindow", .hudWindow), ("sidebar", .sidebar), ("titlebar", .titlebar),
        ("windowBackground", .windowBackground), ("headerView", .headerView), ("sheet", .sheet), ("contentBackground", .contentBackground),
        ("underWindowBackground", .underWindowBackground), ("toolTip", .toolTip), ("fullScreenUI", .fullScreenUI), ("selection", .selection)]
    let breite = 140.0, hoehe = 120.0
    let w = NSWindow(contentRect: NSRect(x: 100, y: 200, width: breite * Double(liste.count), height: hoehe),
                     styleMask: [.borderless], backing: .buffered, defer: false)
    w.isOpaque = false
    w.backgroundColor = .clear
    w.hasShadow = false
    let inhalt = NSView(frame: w.contentLayoutRect)
    for (i, (name, m)) in liste.enumerated() {
        let v = NSVisualEffectView(frame: NSRect(x: Double(i) * breite, y: 0, width: breite, height: hoehe))
        v.material = m; v.blendingMode = .behindWindow; v.state = .active
        let t = NSTextField(labelWithString: name); t.frame = NSRect(x: 4, y: 4, width: breite - 8, height: 16)
        t.font = .systemFont(ofSize: 10); v.addSubview(t)
        inhalt.addSubview(v)
    }
    w.contentView = inhalt
    w.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    // Lage für die Auswertung: Bildschirmkoordinaten (Ursprung oben links) je Kachel.
    let schirm = NSScreen.main!.frame.height
    var lage: [[String: Any]] = []
    for (i, (name, _)) in liste.enumerated() {
        lage.append(["name": name, "x": 100 + Double(i) * breite, "y": schirm - 200 - hoehe, "b": breite, "h": hoehe])
    }
    let d = try! JSONSerialization.data(withJSONObject: lage, options: [.prettyPrinted])
    try? d.write(to: URL(fileURLWithPath: NSString(string: "~/aus/material-lage.json").expandingTildeInPath))
    DispatchQueue.main.asyncAfter(deadline: .now() + sekunden) { app.terminate(nil) }
    app.run()
}

switch args.count > 1 ? args[1] : "" {
case "farben": farben(args[2])
case "bild": bild(Int(args[2])!, Int(args[3])!, Int(args[4])!, args[5])
case "material": material(Double(args[2])!)
default: print("werkzeug farben|bild|material")
}
