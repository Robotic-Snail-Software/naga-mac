// Draws the app icon and writes AppIcon.icns next to this file: swift Icon/make-icon.swift
import AppKit

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

/// Drawn on a 1024-point canvas with y up.
func draw(_ c: CGContext) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    func fill(_ path: CGPath, _ top: Int, _ bottom: Int) {
        c.saveGState()
        c.addPath(path); c.clip()
        let b = path.boundingBox
        c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [color(top), color(bottom)] as CFArray, locations: nil)!,
                             start: CGPoint(x: b.midX, y: b.maxY), end: CGPoint(x: b.midX, y: b.minY), options: [])
        c.restoreGState()
    }
    func rounded(_ r: CGRect, _ radius: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil) }

    // Tile
    let tile = rounded(CGRect(x: 100, y: 100, width: 824, height: 824), 186)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0, 0.35))
    c.addPath(tile); c.setFillColor(color(0x1E2A44)); c.fillPath()
    c.restoreGState()
    fill(tile, 0x35507F, 0x16203A)
    c.addPath(tile); c.clip()

    // Mouse, seen from above
    let body = CGMutablePath()
    body.move(to: CGPoint(x: 560, y: 836))
    body.addCurve(to: CGPoint(x: 810, y: 560), control1: CGPoint(x: 730, y: 836), control2: CGPoint(x: 800, y: 720))
    body.addCurve(to: CGPoint(x: 560, y: 188), control1: CGPoint(x: 826, y: 330), control2: CGPoint(x: 730, y: 188))
    body.addCurve(to: CGPoint(x: 300, y: 560), control1: CGPoint(x: 360, y: 188), control2: CGPoint(x: 286, y: 350))
    body.addCurve(to: CGPoint(x: 560, y: 836), control1: CGPoint(x: 310, y: 720), control2: CGPoint(x: 390, y: 836))
    body.closeSubpath()
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: color(0, 0.45))
    c.addPath(body); c.setFillColor(color(0xE9EEF6)); c.fillPath()
    c.restoreGState()
    fill(body, 0xFAFCFF, 0xC3CEDF)

    // Button split and wheel
    c.saveGState()
    c.addPath(body); c.clip()
    c.setStrokeColor(color(0x8A99B3)); c.setLineWidth(8)
    c.move(to: CGPoint(x: 590, y: 840)); c.addLine(to: CGPoint(x: 590, y: 560))
    c.move(to: CGPoint(x: 280, y: 560)); c.addLine(to: CGPoint(x: 840, y: 560))
    c.strokePath()
    c.restoreGState()
    fill(rounded(CGRect(x: 562, y: 620, width: 56, height: 140), 28), 0x3A4A68, 0x1E2A44)

    // Side keys: 3 across, 4 down, as on the mouse. One is bound.
    let panel = rounded(CGRect(x: 180, y: 214, width: 332, height: 432), 52)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -8), blur: 24, color: color(0, 0.45))
    c.addPath(panel); c.setFillColor(color(0x18233C)); c.fillPath()
    c.restoreGState()
    fill(panel, 0x2B3B5E, 0x141D33)
    for row in 0..<4 {
        for column in 0..<3 {
            let key = rounded(CGRect(x: 206 + CGFloat(column) * 97, y: 535 - CGFloat(row) * 98, width: 86, height: 86), 22)
            if row == 1 && column == 1 { fill(key, 0xFFC766, 0xF08A24) } else { fill(key, 0x6C82AD, 0x4A5F8A) }
        }
    }
}

func png(_ pixels: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let c = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    c.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    draw(c)
    return rep.representation(using: .png, properties: [:])!
}

let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let set = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString)/AppIcon.iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try png(size).write(to: set.appending(path: "icon_\(size)x\(size).png"))
    try png(size * 2).write(to: set.appending(path: "icon_\(size)x\(size)@2x.png"))
}
let tool = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"),
                           arguments: ["-c", "icns", set.path, "-o", folder.appending(path: "AppIcon.icns").path])
tool.waitUntilExit()
try FileManager.default.removeItem(at: set.deletingLastPathComponent())
exit(tool.terminationStatus)
