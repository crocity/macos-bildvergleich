// Probe: welcher Weg liefert SF Symbols als VEKTOR-PDF? (11.12.2026)
import AppKit
let aus = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: aus, withIntermediateDirectories: true)
let img = NSImage(systemSymbolName: "wifi", accessibilityDescription: nil)!
  .withSymbolConfiguration(.init(pointSize: 100, weight: .regular, scale: .medium))!
print("reps:", img.representations.map { String(describing: type(of: $0)) })
func pdfKontext(_ name: String, _ zeichnen: (CGContext, CGRect) -> Void) {
  var box = CGRect(origin: .zero, size: img.size)
  let d = NSMutableData()
  let ctx = CGContext(consumer: CGDataConsumer(data: d)!, mediaBox: &box, nil)!
  ctx.beginPDFPage(nil); zeichnen(ctx, box); ctx.endPDFPage(); ctx.closePDF()
  d.write(toFile: "\(aus)/\(name).pdf", atomically: true)
}
// a) Darstellung direkt
pdfKontext("a-rep") { ctx, box in
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
  img.representations.first!.draw(in: box); NSGraphicsContext.restoreGraphicsState() }
// b) NSImageView -> dataWithPDF
let v = NSImageView(frame: NSRect(origin: .zero, size: img.size)); v.image = img; v.imageScaling = .scaleNone
try! v.dataWithPDF(inside: v.bounds).write(to: URL(fileURLWithPath: "\(aus)/b-view.pdf"))
// c) Text mit NSTextAttachment in PDF
pdfKontext("c-text") { ctx, box in
  NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
  let a = NSTextAttachment(); a.image = img
  NSAttributedString(attachment: a).draw(at: .zero); NSGraphicsContext.restoreGraphicsState() }
// d) PNG 1024 als Maske
let px = 1024, s = CGFloat(px) / max(img.size.width, img.size.height)
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(img.size.width * s), pixelsHigh: Int(img.size.height * s), bitsPerSample: 8,
  samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
img.draw(in: NSRect(x: 0, y: 0, width: img.size.width * s, height: img.size.height * s)); NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(aus)/d-1024.png"))
// e) Glyphen-Pfad per CoreText aus der Symbol-Schrift, falls vorhanden
for n in ["SF Pro", "SF Pro Text", ".SF NS Symbols", "SFSymbolsFallback", ".SFSymbolsFallback"] {
  print("Schrift", n, NSFont(name: n, size: 100) != nil)
}
