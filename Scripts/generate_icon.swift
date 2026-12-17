#!/usr/bin/env swift
import AppKit
import CoreGraphics
import SwiftUI

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output_iconset_dir> [source_image_path]\n", stderr)
    exit(1)
}

let outputDir = CommandLine.arguments[1]
let fm = FileManager.default
try? fm.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let projectRoot = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let defaultSourcePath = projectRoot.appendingPathComponent("Assets/AppIcon-Source.jpg").path
let sourcePath = CommandLine.arguments.count >= 3 ? CommandLine.arguments[2] : defaultSourcePath

guard let sourceNSImage = NSImage(contentsOfFile: sourcePath),
      let sourceCGImage = sourceNSImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Error: Could not load source icon artwork at \(sourcePath)\n", stderr)
    exit(1)
}

/// Builds Apple's exact native macOS continuous squircle path inside `rect`.
func appleSquirclePath(in rect: CGRect) -> CGPath {
    let cornerRadius = rect.width * 0.2237
    return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        .path(in: rect)
        .cgPath
}

func renderMaster1024() -> CGImage? {
    let size = 1024
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.interpolationQuality = .high
    ctx.setShouldAntialias(true)
    ctx.setAllowsAntialiasing(true)

    // Official Apple macOS HIG Icon Grid: 824x824 squircle inside 1024x1024 canvas
    let iconSize: CGFloat = 824.0
    let origin = (s - iconSize) / 2.0
    let iconRect = CGRect(x: origin, y: origin, width: iconSize, height: iconSize)
    let squircle = appleSquirclePath(in: iconRect)

    // 1. Soft ambient Dock drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 34, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.36))
    ctx.addPath(squircle)
    ctx.setFillColor(CGColor(red: 0.04, green: 0.12, blue: 0.24, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // 2. Tight contact shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -5), blur: 10, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.22))
    ctx.addPath(squircle)
    ctx.setFillColor(CGColor(red: 0.04, green: 0.12, blue: 0.24, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // 3. Clipped full-bleed artwork inside the Apple continuous squircle
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Slight 3% zoom to ensure zero edge artifacts and generous dial presence
    let drawRect = iconRect.insetBy(dx: -12, dy: -12)
    ctx.draw(sourceCGImage, in: drawRect)

    // Subtle Apple top-down glass sheen across top edge
    let sheenColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.14),
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.0)
    ] as CFArray
    if let sheen = CGGradient(colorsSpace: colorSpace, colors: sheenColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            sheen,
            start: CGPoint(x: iconRect.midX, y: iconRect.maxY),
            end: CGPoint(x: iconRect.midX, y: iconRect.maxY - iconSize * 0.28),
            options: []
        )
    }

    // Crisp 1.5px inner specular rim highlight
    ctx.addPath(squircle)
    ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.24))
    ctx.setLineWidth(3.0)
    ctx.strokePath()
    ctx.restoreGState()

    // Subtle outer hairline definition for light backgrounds
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.setStrokeColor(CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.12))
    ctx.setLineWidth(1.0)
    ctx.strokePath()
    ctx.restoreGState()

    return ctx.makeImage()
}

func resizedPNGData(from master: CGImage, pixelSize: Int) -> Data? {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixelSize,
        height: pixelSize,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.interpolationQuality = .high
    ctx.setShouldAntialias(true)
    ctx.draw(master, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))

    guard let scaled = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: scaled)
    return rep.representation(using: .png, properties: [:])
}

guard let master = renderMaster1024() else {
    fputs("Error: Failed to render master 1024px icon\n", stderr)
    exit(1)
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
    if let data = resizedPNGData(from: master, pixelSize: px) {
        let dest = (outputDir as NSString).appendingPathComponent(filename)
        try? data.write(to: URL(fileURLWithPath: dest))
    }
}

print("Generated Apple-style macOS iconset at \(outputDir)")
