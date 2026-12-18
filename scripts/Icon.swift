import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for side in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let n = side * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x: CGFloat(n)/1024, y: CGFloat(n)/1024)
        func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
            NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
        }
        let base = NSBezierPath(roundedRect: NSRect(x: 78, y: 78, width: 868, height: 868), xRadius: 195, yRadius: 195)
        NSGradient(starting: color(0.09,0.08,0.16), ending: color(0.22,0.19,0.33))!.draw(in: base, angle: 85)
        func ribbon(_ points: [(CGFloat,CGFloat)], from: NSColor, to: NSColor) {
            let path = NSBezierPath()
            for (i,p) in points.enumerated() {
                let pt = NSPoint(x:p.0,y:p.1)
                if i == 0 { path.move(to:pt) } else { path.line(to:pt) }
            }
            path.close()
            NSGradient(starting:from,ending:to)!.draw(in:path,angle:25)
        }
        let violet = color(0.53,0.35,0.98), ice = color(0.84,0.8,1)
        ribbon([(266,657),(758,452),(758,295),(266,494)],from:color(0.27,0.15,0.58),to:violet)
        ribbon([(266,657),(758,856),(758,693),(266,494)],from:violet,to:ice)
        ribbon([(266,168),(758,367),(758,530),(266,331)],from:violet,to:ice)
        NSGraphicsContext.current = nil
        let filename = "icon_\(side)x\(side)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(filename))
    }
}
