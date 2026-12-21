import AppKit
import CoreGraphics
import Foundation

// Generates a crisp blue NotchPocket mascot AppIcon.icns using pure CoreGraphics.
let fm = FileManager.default
let outputIconset = URL(fileURLWithPath: "build/AppIcon.iconset")
let outputIcns = URL(fileURLWithPath: "build/AppIcon.icns")

try? fm.removeItem(at: outputIconset)
try fm.createDirectory(at: outputIconset, withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )
    guard let rep else { return nil }
    NSGraphicsContext.saveGraphicsState()
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext
    cg.clear(CGRect(x: 0, y: 0, width: s, height: s))

    // Outer rounded square body
    let pad = s * 0.08
    let bodyRect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let bodyPath = CGPath(roundedRect: bodyRect, cornerWidth: s * 0.24, cornerHeight: s * 0.24, transform: nil)
    cg.saveGState()
    cg.addPath(bodyPath)
    cg.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bodyColors = [
        CGColor(red: 0.16, green: 0.44, blue: 0.98, alpha: 1.0),
        CGColor(red: 0.04, green: 0.16, blue: 0.56, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bodyColors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(grad, start: CGPoint(x: s / 2, y: s), end: CGPoint(x: s / 2, y: 0), options: [])
    }
    cg.restoreGState()

    // Inner dark visor recess (resembles pocket/notch)
    let visorRect = CGRect(x: s * 0.18, y: s * 0.30, width: s * 0.64, height: s * 0.44)
    let visorPath = CGPath(roundedRect: visorRect, cornerWidth: s * 0.17, cornerHeight: s * 0.17, transform: nil)
    cg.setFillColor(red: 0.02, green: 0.06, blue: 0.20, alpha: 1.0)
    cg.addPath(visorPath)
    cg.fillPath()

    // Cute white face inside the pocket
    let faceRect = CGRect(x: s * 0.24, y: s * 0.34, width: s * 0.52, height: s * 0.36)
    let facePath = CGPath(roundedRect: faceRect, cornerWidth: s * 0.16, cornerHeight: s * 0.16, transform: nil)
    cg.setFillColor(red: 0.97, green: 0.98, blue: 1.0, alpha: 1.0)
    cg.addPath(facePath)
    cg.fillPath()

    // Eyes
    let eyeR = s * 0.052
    let eyeY = s * 0.51
    cg.setFillColor(red: 0.06, green: 0.08, blue: 0.16, alpha: 1.0)
    cg.fillEllipse(in: CGRect(x: s * 0.36 - eyeR, y: eyeY - eyeR, width: eyeR * 2, height: eyeR * 2))
    cg.fillEllipse(in: CGRect(x: s * 0.64 - eyeR, y: eyeY - eyeR, width: eyeR * 2, height: eyeR * 2))

    // Eye highlights
    let hlR = s * 0.018
    cg.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
    cg.fillEllipse(in: CGRect(x: s * 0.375 - hlR, y: eyeY + eyeR * 0.25 - hlR, width: hlR * 2, height: hlR * 2))
    cg.fillEllipse(in: CGRect(x: s * 0.655 - hlR, y: eyeY + eyeR * 0.25 - hlR, width: hlR * 2, height: hlR * 2))

    // Smile arc
    cg.setStrokeColor(red: 0.06, green: 0.08, blue: 0.16, alpha: 1.0)
    cg.setLineWidth(max(1.5, s * 0.032))
    cg.setLineCap(.round)
    cg.move(to: CGPoint(x: s * 0.44, y: s * 0.44))
    cg.addQuadCurve(to: CGPoint(x: s * 0.56, y: s * 0.44), control: CGPoint(x: s * 0.50, y: s * 0.39))
    cg.strokePath()

    // Front pocket lip curve
    let lipPath = CGMutablePath()
    lipPath.move(to: CGPoint(x: pad, y: s * 0.42))
    lipPath.addQuadCurve(to: CGPoint(x: s - pad, y: s * 0.42), control: CGPoint(x: s * 0.5, y: s * 0.22))
    lipPath.addLine(to: CGPoint(x: s - pad, y: pad))
    lipPath.addLine(to: CGPoint(x: pad, y: pad))
    lipPath.closeSubpath()

    cg.saveGState()
    cg.addPath(bodyPath)
    cg.clip()
    cg.addPath(lipPath)
    cg.clip()
    let lipColors = [
        CGColor(red: 0.19, green: 0.49, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.05, green: 0.22, blue: 0.72, alpha: 1.0)
    ] as CFArray
    if let lipGrad = CGGradient(colorsSpace: colorSpace, colors: lipColors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(lipGrad, start: CGPoint(x: s / 2, y: s * 0.45), end: CGPoint(x: s / 2, y: pad), options: [])
    }
    cg.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (filename, size) in specs {
    if let data = renderIcon(size: size) {
        try data.write(to: outputIconset.appendingPathComponent(filename))
    }
}

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", outputIconset.path, "-o", outputIcns.path]
try proc.run()
proc.waitUntilExit()
if proc.terminationStatus != 0 {
    exit(proc.terminationStatus)
}
print("Generated \(outputIcns.path)")
