// SF Symbols für Cloud-OS als Vektor (PDF) exportieren und die Skalen messen (11.12.2026, Daniel: „original SF“).
// Aufruf: swift export.swift namen.tsv <ausgabe>   -> <ausgabe>/pdf/<gewicht>/<logisch>.pdf, messung.txt, fehlt.txt
import AppKit
let args = CommandLine.arguments
let zeilen = try! String(contentsOfFile: args[1], encoding: .utf8).split(separator: "\n")
let aus = args[2]
let gewichte: [(String, NSFont.Weight)] = [("light", .light), ("regular", .regular), ("medium", .medium),
                                         ("semibold", .semibold), ("bold", .bold), ("heavy", .heavy)]
let punkt: CGFloat = 100
var fehlt: [String] = [], genommen: [String] = [], groessen: [String] = []
func bild(_ spec: String, _ cfg: NSImage.SymbolConfiguration) -> (NSImage, String)? {
  for kandidat in spec.split(separator: "|") {
    let teile = kandidat.split(separator: "@"); let name = String(teile[0])
    let img: NSImage?
    if teile.count > 1, let v = Double(teile[1]) { img = NSImage(systemSymbolName: name, variableValue: v, accessibilityDescription: nil) }
    else { img = NSImage(systemSymbolName: name, accessibilityDescription: nil) }
    if let i = img?.withSymbolConfiguration(cfg) { return (i, String(kandidat)) }
  }
  return nil
}
// PDF rastert AppKit (Probe 11.12.2026) -> PNG, längste Seite 1024 px, Alpha = Form (Vektor wird auf ivana nachgezeichnet).
func png(_ img: NSImage, _ pfad: String) {
  let s = 1024 / max(img.size.width, img.size.height)
  let w = Int((img.size.width * s).rounded()), h = Int((img.size.height * s).rounded())
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  img.draw(in: NSRect(x: 0, y: 0, width: w, height: h)); NSGraphicsContext.restoreGraphicsState()
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: pfad))
}
func pdf(_ img: NSImage, _ pfad: String) {
  var box = CGRect(origin: .zero, size: img.size)
  let daten = NSMutableData()
  let ctx = CGContext(consumer: CGDataConsumer(data: daten)!, mediaBox: &box, nil)!
  ctx.beginPDFPage(nil)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
  img.draw(in: box)
  NSGraphicsContext.restoreGraphicsState()
  ctx.endPDFPage(); ctx.closePDF()
  daten.write(toFile: pfad, atomically: true)
}
for (g, w) in gewichte {
  try? FileManager.default.createDirectory(atPath: "\(aus)/png/\(g)", withIntermediateDirectories: true)
  for z in zeilen {
    let t = z.split(separator: "\t"); let logisch = String(t[0])
    guard let (img, k) = bild(String(t[1]), NSImage.SymbolConfiguration(pointSize: punkt, weight: w, scale: .medium)) else {
      if g == "regular" { fehlt.append("\(logisch)\t\(t[1])") }; continue }
    png(img, "\(aus)/png/\(g)/\(logisch).png")
    groessen.append("\(g)\t\(logisch)\t\(img.size.width)\t\(img.size.height)")
    if g == "regular" { genommen.append("\(logisch)\t\(k)\t\(img.size.width)x\(img.size.height)") }
  }
}
// Skalen: Bildhöhe und alignmentRect bei 13 pt und 100 pt, je Skala, für Kontrollsymbole.
var m: [String] = []
let f13 = NSFont.systemFont(ofSize: 13)
m.append("schrift 13pt capHeight \(f13.capHeight) xHeight \(f13.xHeight) ascender \(f13.ascender) descender \(f13.descender)")
for pt: CGFloat in [13, 100] {
  for n in ["magnifyingglass", "circle", "gearshape", "wifi", "square", "bell"] {
    for (s, sk) in [("klein", NSImage.SymbolScale.small), ("mittel", .medium), ("gross", .large)] {
      if let i = NSImage(systemSymbolName: n, accessibilityDescription: nil)?
          .withSymbolConfiguration(.init(pointSize: pt, weight: .regular, scale: sk)) {
        let a = i.alignmentRect
        m.append("\(n)\t\(Int(pt))pt\t\(s)\tbild \(i.size.width)x\(i.size.height)\talign \(a.size.width)x\(a.size.height)")
      }
    }
  }
}
try! m.joined(separator: "\n").write(toFile: "\(aus)/messung.txt", atomically: true, encoding: .utf8)
try! genommen.joined(separator: "\n").write(toFile: "\(aus)/genommen.tsv", atomically: true, encoding: .utf8)
try! fehlt.joined(separator: "\n").write(toFile: "\(aus)/fehlt.txt", atomically: true, encoding: .utf8)
try! groessen.joined(separator: "\n").write(toFile: "\(aus)/groessen.tsv", atomically: true, encoding: .utf8)
print("genommen", genommen.count, "fehlt", fehlt.count)
