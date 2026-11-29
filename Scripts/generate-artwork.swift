import AppKit

enum ArtworkError: Error {
    case encodingFailed
}

func render(width: Int, height: Int, to url: URL, draw: () -> Void) throws {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw ArtworkError.encodingFailed
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    draw()
    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        throw ArtworkError.encodingFailed
    }
    try data.write(to: url, options: .atomic)
}

func mark(in rect: CGRect) {
    let size = rect.width
    let tile = rect.insetBy(dx: size * 0.105, dy: size * 0.105)
    let outline = NSBezierPath(roundedRect: tile, xRadius: size * 0.18, yRadius: size * 0.18)
    NSColor(white: 0.11, alpha: 1).setFill()
    outline.fill()
    NSColor(white: 0.35, alpha: 1).setStroke()
    outline.lineWidth = max(1, size * 0.009)
    outline.stroke()

    let slit = CGRect(x: rect.minX + size * 0.245, y: rect.minY + size * 0.43,
                      width: size * 0.51, height: size * 0.20)
    NSColor(white: 0.82, alpha: 1).setFill()
    NSBezierPath(roundedRect: slit, xRadius: size * 0.10, yRadius: size * 0.10).fill()

    let notch = CGRect(x: rect.minX + size * 0.37, y: rect.minY + size * 0.52,
                       width: size * 0.26, height: size * 0.16)
    NSColor(white: 0.11, alpha: 1).setFill()
    NSBezierPath(roundedRect: notch, xRadius: size * 0.055, yRadius: size * 0.055).fill()
}

let iconset = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 1 ? "" : "@2x"
        let pixels = size * scale
        try render(width: pixels, height: pixels,
                   to: iconset.appendingPathComponent("icon_\(size)x\(size)\(suffix).png")) {
            mark(in: CGRect(x: 0, y: 0, width: CGFloat(pixels), height: CGFloat(pixels)))
        }
    }
}
if CommandLine.arguments.count == 3 {
    try render(width: 660, height: 400, to: URL(fileURLWithPath: CommandLine.arguments[2])) {
        NSColor(white: 0.10, alpha: 1).setFill()
        NSBezierPath(rect: CGRect(x: 0, y: 0, width: 660, height: 400)).fill()
        mark(in: CGRect(x: 295, y: 308, width: 70, height: 70))
        let label = "Drag Aperture to Applications" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 19, weight: .medium),
            .foregroundColor: NSColor(white: 0.90, alpha: 1)
        ]
        let width = label.size(withAttributes: attributes).width
        label.draw(at: CGPoint(x: (660 - width) / 2, y: 78), withAttributes: attributes)
    }
}
