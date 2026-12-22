// FT-137 QA : rend chaque page de chaque PDF d'un dossier en JPEG (PDFKit,
// macOS), à côté du PDF : <nom>-p<n>.jpg, 5 px par mm, JPEG qualité 0,8.
//
//   swift tool/qa/ft137_pdf_pages.swift refs/editeur-dispositions/pdf
import AppKit
import PDFKit

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let files = try FileManager.default.contentsOfDirectory(
  at: dir, includingPropertiesForKeys: nil
).filter { $0.pathExtension == "pdf" }.sorted { $0.path < $1.path }
let scale: CGFloat = 5 / (72 / 25.4)  // 5 px par mm

for url in files {
  guard let doc = PDFDocument(url: url) else { continue }
  for i in 0..<doc.pageCount {
    guard let page = doc.page(at: i) else { continue }
    let box = page.bounds(for: .mediaBox)
    let w = Int(box.width * scale)
    let h = Int(box.height * scale)
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h,
      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext
    cg.setFillColor(NSColor.white.cgColor)
    cg.fill(CGRect(x: 0, y: 0, width: w, height: h))
    cg.scaleBy(x: scale, y: scale)
    page.draw(with: .mediaBox, to: cg)
    NSGraphicsContext.restoreGraphicsState()
    let name = url.deletingPathExtension().lastPathComponent
    let out = dir.appendingPathComponent("\(name)-p\(i + 1).jpg")
    try rep.representation(using: .jpeg, properties: [.compressionFactor: 0.8])!.write(to: out)
    print(out.lastPathComponent, w, "x", h)
  }
}
