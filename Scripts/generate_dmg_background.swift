#!/usr/bin/env swift
import AppKit
import CoreGraphics

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_dmg_background.swift <output_png_path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let width = 660
let height = 400
let w = CGFloat(width)
let h = CGFloat(height)

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: width,
    pixelsHigh: height,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Failed to create bitmap image rep\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else { exit(1) }
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext
let colorSpace = CGColorSpaceCreateDeviceRGB()

// Soft macOS light gradient background
let bgColors = [
    CGColor(red: 0.95, green: 0.97, blue: 1.00, alpha: 1.0),
    CGColor(red: 0.89, green: 0.93, blue: 0.98, alpha: 1.0)
] as CFArray
if let gradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: 0, y: h),
        end: CGPoint(x: w, y: 0),
        options: []
    )
}

// Subtle top accent bar
let topBarColors = [
    CGColor(red: 0.02, green: 0.44, blue: 0.85, alpha: 1.0),
    CGColor(red: 0.04, green: 0.72, blue: 0.92, alpha: 1.0)
] as CFArray
ctx.saveGState()
ctx.clip(to: CGRect(x: 0, y: h - 5, width: w, height: 5))
if let barGrad = CGGradient(colorsSpace: colorSpace, colors: topBarColors, locations: [0.0, 1.0]) {
    ctx.drawLinearGradient(barGrad, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: h), options: [])
}
ctx.restoreGState()

// Center directional arrow (between left icon at x=180 and right icon at x=480, y=200)
let arrowY: CGFloat = 205
ctx.saveGState()
ctx.setStrokeColor(CGColor(red: 0.04, green: 0.48, blue: 0.86, alpha: 0.65))
ctx.setLineWidth(4.0)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)

ctx.move(to: CGPoint(x: 288, y: arrowY))
ctx.addLine(to: CGPoint(x: 372, y: arrowY))
ctx.move(to: CGPoint(x: 356, y: arrowY + 13))
ctx.addLine(to: CGPoint(x: 372, y: arrowY))
ctx.addLine(to: CGPoint(x: 356, y: arrowY - 13))
ctx.strokePath()
ctx.restoreGState()

// Helper for centered text
func drawCenteredText(_ text: String, y: CGFloat, font: NSFont, color: NSColor) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
    ]
    let str = NSAttributedString(string: text, attributes: attrs)
    let size = str.size()
    let rect = CGRect(x: 0, y: y, width: w, height: size.height + 4)
    str.draw(in: rect)
}

drawCenteredText(
    "SpeedPulse",
    y: h - 58,
    font: NSFont.systemFont(ofSize: 24, weight: .bold),
    color: NSColor(red: 0.07, green: 0.14, blue: 0.28, alpha: 1.0)
)

drawCenteredText(
    "100% Free Internet Speed Test for macOS",
    y: h - 82,
    font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
    color: NSColor(red: 0.32, green: 0.41, blue: 0.54, alpha: 1.0)
)

drawCenteredText(
    "Drag SpeedPulse to Applications  •  Arrastra SpeedPulse a Aplicaciones",
    y: 40,
    font: NSFont.systemFont(ofSize: 12.5, weight: .semibold),
    color: NSColor(red: 0.18, green: 0.27, blue: 0.42, alpha: 0.88)
)

NSGraphicsContext.restoreGraphicsState()

if let pngData = rep.representation(using: .png, properties: [:]) {
    let url = URL(fileURLWithPath: outputPath)
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? pngData.write(to: url)
    print("Generated DMG background at \(outputPath)")
} else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}
