// Draws the drag arrow and "Drag to Applications" over a 1280×800 gradient and writes
// the 2x and 1x PNGs that make-styled-dmg.sh combines into one multi-resolution TIFF.
//
//   swift decorate.swift gradient.png out@2x.png out.png
//
// Geometry is in 1x points (window content 640×400); icons sit at (160,190) and (480,190).
import AppKit

let args = CommandLine.arguments
guard args.count == 4, let base = NSImage(contentsOfFile: args[1]) else {
    FileHandle.standardError.write("usage: decorate.swift gradient.png out@2x.png out.png\n".data(using: .utf8)!)
    exit(64)
}

func render(scale: CGFloat) -> NSBitmapImageRep {
    let w = Int(640 * scale), h = Int(400 * scale)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    ctx.imageInterpolation = .high
    NSGraphicsContext.current = ctx
    base.draw(in: NSRect(x: 0, y: 0, width: w, height: h))

    let cg = ctx.cgContext
    cg.scaleBy(x: scale, y: scale)
    // Flip to Finder's top-left coordinates.
    cg.translateBy(x: 0, y: 400); cg.scaleBy(x: 1, y: -1)

    let ink = NSColor(white: 1, alpha: 0.92)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.18)
    shadow.shadowBlurRadius = 3
    shadow.shadowOffset = NSSize(width: 0, height: 1)   // flipped context: +1 is downward
    shadow.set()

    // Curved arrow from the app (right edge ~x 236) to Applications (left edge ~x 404).
    let start = CGPoint(x: 254, y: 196), end = CGPoint(x: 384, y: 196)
    let arc = CGMutablePath()
    arc.move(to: start)
    arc.addQuadCurve(to: end, control: CGPoint(x: 320, y: 160))
    cg.setStrokeColor(ink.cgColor)
    cg.setLineWidth(2.5)
    cg.setLineCap(.round); cg.setLineJoin(.round)
    cg.addPath(arc); cg.strokePath()

    // Arrowhead along the curve's end tangent (control → end).
    let dx = end.x - 320, dy = end.y - 160
    let a = atan2(dy, dx), len: CGFloat = 11, spread: CGFloat = .pi / 5.5
    let head = CGMutablePath()
    head.move(to: CGPoint(x: end.x - len * cos(a - spread), y: end.y - len * sin(a - spread)))
    head.addLine(to: end)
    head.addLine(to: CGPoint(x: end.x - len * cos(a + spread), y: end.y - len * sin(a + spread)))
    cg.addPath(head); cg.strokePath()

    // Label under the arrow, centered between the icons.
    let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
    let text = NSAttributedString(string: "Drag to Applications", attributes: attrs)
    let size = text.size()
    // NSString drawing honors the flipped state of the current NSGraphicsContext only if it says so.
    let flipped = NSGraphicsContext(cgContext: cg, flipped: true)
    NSGraphicsContext.current = flipped
    text.draw(at: NSPoint(x: 320 - size.width / 2, y: 214))
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

for (scale, path) in [(CGFloat(2), args[2]), (CGFloat(1), args[3])] {
    let rep = render(scale: scale)
    rep.size = NSSize(width: 640, height: 400)   // 72/144 dpi so tiffutil pairs them
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
