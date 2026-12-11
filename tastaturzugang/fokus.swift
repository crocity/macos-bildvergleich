// Paket 3 Cloud-OS (11.12.2026): systemweiter Tastaturfokus per AX -- vorderes Programm, fokussiertes Element (Rolle,
// Titel, Beschreibung), dazu Main/Focused des ersten Fensters von TextEdit. Nur lesen.
import ApplicationServices
import AppKit
func a(_ e: AXUIElement, _ n: String) -> AnyObject? { var v: AnyObject?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v : nil }
func s(_ o: AnyObject?) -> String { o.map { "\($0)" } ?? "-" }
let sys = AXUIElementCreateSystemWide()
var out = "vorn=\(NSWorkspace.shared.frontmostApplication?.localizedName ?? "-")"
if let app = a(sys, kAXFocusedApplicationAttribute as String) {
  let ap = app as! AXUIElement
  out += " axapp=\(s(a(ap, "AXTitle")))"
  if let f = a(ap, kAXFocusedUIElementAttribute as String) {
    let e = f as! AXUIElement
    out += " fokus=\(s(a(e, "AXRole")))/\(s(a(e, "AXSubrole")))/\(s(a(e, "AXTitle")))/\(s(a(e, "AXDescription")))/sel=\(s(a(e, "AXSelected")))"
  } else { out += " fokus=-" }
}
print(out)
