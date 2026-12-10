// Accessibility-Helfer fuer den Leih-Mac (10.12.2026): Spotlight-Baum ausgeben, Knopf druecken, Element finden.
//   ax trusted                     -> 1/0 (AXIsProcessTrusted)
//   ax dump [prozess]              -> Baum mit Rolle, Titel/Beschreibung, Position, Groesse (Punkte)
//   ax press [prozess] Titel...    -> erstes Element, dessen Titel/Beschreibung/Kennung einen der Titel enthaelt, AXPress
//   ax find [prozess] Titel...     -> "x y w h" des ersten Treffers (Exit 1 wenn keiner)
import Cocoa
import ApplicationServices

let args = Array(CommandLine.arguments.dropFirst())
guard let mode = args.first else { print("ax trusted|dump|press|find"); exit(2) }
if mode == "trusted" { print(AXIsProcessTrusted() ? "1" : "0"); exit(0) }
let procName = args.count > 1 ? args[1] : "Spotlight"
let needles = Array(args.dropFirst(2)).map { $0.lowercased() }

func attr(_ e: AXUIElement, _ a: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil
}
func s(_ e: AXUIElement, _ a: String) -> String {
    guard let v = attr(e, a) else { return "" }
    if let t = v as? String { return t }
    return ""
}
func frame(_ e: AXUIElement) -> CGRect? {
    guard let pv = attr(e, kAXPositionAttribute), let sv = attr(e, kAXSizeAttribute) else { return nil }
    var p = CGPoint.zero; var z = CGSize.zero
    AXValueGetValue(pv as! AXValue, .cgPoint, &p); AXValueGetValue(sv as! AXValue, .cgSize, &z)
    return CGRect(origin: p, size: z)
}
func walk(_ e: AXUIElement, _ d: Int, _ visit: (AXUIElement, Int) -> Bool) {
    if d > 40 || !visit(e, d) { return }
    if let ch = attr(e, kAXChildrenAttribute) as? [AXUIElement] { for c in ch { walk(c, d + 1, visit) } }
}

var apps = NSWorkspace.shared.runningApplications.filter {
    $0.localizedName == procName || $0.bundleIdentifier == procName || ($0.bundleIdentifier ?? "").hasSuffix("." + procName)
        || (Int32(procName) != nil && $0.processIdentifier == Int32(procName)!)
}
if apps.isEmpty, let pid = Int32(procName), let a = NSRunningApplication(processIdentifier: pid) { apps = [a] }
if apps.isEmpty && mode == "dump" {
    for a in NSWorkspace.shared.runningApplications where (a.localizedName ?? "").lowercased().contains("spot") || (a.bundleIdentifier ?? "").lowercased().contains("spot") {
        print("# Kandidat \(a.localizedName ?? "?") \(a.bundleIdentifier ?? "") pid \(a.processIdentifier)")
    }
}
guard !apps.isEmpty else { FileHandle.standardError.write("kein Prozess \(procName)\n".data(using: .utf8)!); exit(3) }

var found: AXUIElement? = nil
for app in apps {
    let root = AXUIElementCreateApplication(app.processIdentifier)
    if mode == "dump" { print("# \(app.localizedName ?? "?") pid \(app.processIdentifier) \(app.bundleIdentifier ?? "") trusted=\(AXIsProcessTrusted())") }
    var tops: [AXUIElement] = []
    if let w = attr(root, kAXWindowsAttribute) as? [AXUIElement] { tops += w }
    if tops.isEmpty, let ch = attr(root, kAXChildrenAttribute) as? [AXUIElement] { tops += ch }
    for top in tops {
        walk(top, 0) { el, d in
            if found != nil { return false }
            let role = s(el, kAXRoleAttribute), sub = s(el, kAXSubroleAttribute)
            let title = s(el, kAXTitleAttribute), desc = s(el, kAXDescriptionAttribute)
            let ident = s(el, kAXIdentifierAttribute), help = s(el, kAXHelpAttribute)
            var val = s(el, kAXValueAttribute); if val.count > 80 { val = String(val.prefix(80)) + "…" }
            let sel = (attr(el, kAXSelectedAttribute) as? Bool) == true ? " SELECTED" : ""
            let foc = (attr(el, kAXFocusedAttribute) as? Bool) == true ? " FOCUSED" : ""
            if mode == "dump" {
                var f = "-"
                if let r = frame(el) { f = String(format: "%.1f,%.1f %.1fx%.1f", r.minX, r.minY, r.width, r.height) }
                print(String(repeating: "  ", count: d) + "\(role)\(sub.isEmpty ? "" : "/" + sub) [\(f)] t=\"\(title)\" d=\"\(desc)\" v=\"\(val)\" id=\"\(ident)\" h=\"\(help)\"\(sel)\(foc)")
            } else {
                let hay = [title, desc, ident, val].joined(separator: " | ").lowercased()
                if needles.contains(where: { hay.contains($0) }) && (mode == "find" || role.contains("Button") || role.contains("Link")) { found = el; return false }
            }
            return true
        }
    }
}
if mode == "dump" { exit(0) }
guard let el = found else { FileHandle.standardError.write("nicht gefunden\n".data(using: .utf8)!); exit(1) }
if mode == "find" {
    if let r = frame(el) { print(String(format: "%.0f %.0f %.0f %.0f", r.minX, r.minY, r.width, r.height)) }
    exit(0)
}
let r = AXUIElementPerformAction(el, kAXPressAction as CFString)
print("press -> \(r.rawValue)")
exit(r == .success ? 0 : 1)
