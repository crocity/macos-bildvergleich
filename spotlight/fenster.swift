// Fensterbesitzer auf dem Schirm ausgeben (Name, PID, Ebene, Rahmen) -- 10.12.2026, Spotlight-Prozess finden.
import CoreGraphics
let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
for w in l {
    let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    func n(_ k: String) -> Int { Int((b[k] as? Double) ?? Double((b[k] as? Int) ?? 0)) }
    print("\(w[kCGWindowOwnerName as String] ?? "?")\t\(w[kCGWindowOwnerPID as String] ?? 0)\t\(w[kCGWindowLayer as String] ?? 0)\t\(n("X"))\t\(n("Y"))\t\(n("Width"))\t\(n("Height"))\t\(w[kCGWindowName as String] ?? "")")
}
