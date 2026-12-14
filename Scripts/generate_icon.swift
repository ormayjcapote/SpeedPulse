#!/usr/bin/env swift
import AppKit
import CoreGraphics

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output_iconset_dir>\n", stderr)
    exit(1)
}

let outputDir = CommandLine.arguments[1]
let fm = FileManager.default
try? fm.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    guard let rep = NSBitmapImageRep(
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
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext

    let rect = CGRect(x: 0, y: 0, width: s, height: s)
    let inset = s * 0.08
    let iconRect = rect.insetBy(dx: inset, dy: inset)
    let cornerRadius = iconRect.width * 0.225

    // Background macOS squircle path
    let bgPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    // Deep slate-blue to vibrant ocean gradient
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.05, green: 0.11, blue: 0.23, alpha: 1.0),
        CGColor(red: 0.04, green: 0.23, blue: 0.44, alpha: 1.0),
        CGColor(red: 0.03, green: 0.40, blue: 0.64, alpha: 1.0)
    ] as CFArray
    if let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
        ctx.drawLinearGradient(
            bgGradient,
            start: CGPoint(x: iconRect.minX, y: iconRect.maxY),
            end: CGPoint(x: iconRect.maxX, y: iconRect.minY),
            options: []
        )
    }

    // Ambient radial glow in center
    let glowColors = [
        CGColor(red: 0.14, green: 0.82, blue: 0.99, alpha: 0.28),
        CGColor(red: 0.14, green: 0.82, blue: 0.99, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
        let glowCenter = CGPoint(x: s * 0.5, y: s * 0.48)
        ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: s * 0.36, options: [])
    }

    // Subtle inner top highlight border
    ctx.addPath(bgPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.18))
    ctx.setLineWidth(max(1.0, s * 0.012))
    ctx.strokePath()

    // Gauge geometry (CoreGraphics y-up coordinate system)
    let center = CGPoint(x: s * 0.5, y: s * 0.46)
    let radius = s * 0.27
    let trackWidth = s * 0.062

    // Angles in CG (radians, counter-clockwise from 0 = right)
    // Start at bottom-left (215 deg) clockwise to bottom-right (-35 deg)
    let startRad = CGFloat(215.0 * .pi / 180.0)
    let endRad = CGFloat(-35.0 * .pi / 180.0)
    let activeEndRad = CGFloat(32.0 * .pi / 180.0) // ~73% full

    // Track arc
    ctx.setLineCap(.round)
    ctx.setLineWidth(trackWidth)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.16))
    ctx.addArc(center: center, radius: radius, startAngle: startRad, endAngle: endRad, clockwise: true)
    ctx.strokePath()

    // Active neon cyan arc
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: s * 0.035, color: CGColor(red: 0.16, green: 0.86, blue: 1.0, alpha: 0.7))
    ctx.setLineWidth(trackWidth)
    ctx.setStrokeColor(CGColor(red: 0.20, green: 0.86, blue: 1.0, alpha: 1.0))
    ctx.addArc(center: center, radius: radius, startAngle: startRad, endAngle: activeEndRad, clockwise: true)
    ctx.strokePath()
    ctx.restoreGState()

    // Needle pointing to activeEndRad
    let needleLen = radius * 0.78
    let needleTip = CGPoint(
        x: center.x + cos(activeEndRad) * needleLen,
        y: center.y + sin(activeEndRad) * needleLen
    )
    ctx.setLineCap(.round)
    ctx.setLineWidth(s * 0.038)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.96))
    ctx.move(to: center)
    ctx.addLine(to: needleTip)
    ctx.strokePath()

    // Center hub
    let hubRadius = s * 0.052
    let hubRect = CGRect(x: center.x - hubRadius, y: center.y - hubRadius, width: hubRadius * 2, height: hubRadius * 2)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillEllipse(in: hubRect)

    let innerHubR = s * 0.022
    let innerHubRect = CGRect(x: center.x - innerHubR, y: center.y - innerHubR, width: innerHubR * 2, height: innerHubR * 2)
    ctx.setFillColor(CGColor(red: 0.05, green: 0.35, blue: 0.65, alpha: 1))
    ctx.fillEllipse(in: innerHubRect)

    // Bottom pulse accent pill
    let pillW = s * 0.24
    let pillH = s * 0.038
    let pillRect = CGRect(x: center.x - pillW / 2, y: s * 0.21, width: pillW, height: pillH)
    let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillH / 2, cornerHeight: pillH / 2, transform: nil)
    ctx.addPath(pillPath)
    ctx.setFillColor(CGColor(red: 0.22, green: 0.90, blue: 0.66, alpha: 0.95))
    ctx.fillPath()

    ctx.restoreGState()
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

for (filename, px) in specs {
    if let data = renderIcon(size: px) {
        let dest = (outputDir as NSString).appendingPathComponent(filename)
        try? data.write(to: URL(fileURLWithPath: dest))
    }
}
print("Generated iconset at \(outputDir)")
