#!/usr/bin/env swift
import AppKit

guard CommandLine.arguments.count > 1 else {
    print("Usage: generate_menubar_icon.swift <output_dir>")
    exit(1)
}

let outputDir = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

func render(size: Int) -> NSImage {
    let img = NSImage(size: NSSize(width: size, height: size))
    img.lockFocus()

    let bounds = NSRect(x: 0, y: 0, width: size, height: size)
    NSColor.clear.setFill()
    bounds.fill()

    // "gt" in black (template images are tinted by macOS)
    let fontSize = CGFloat(size) * 0.52
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .bold),
        .foregroundColor: NSColor.black,
    ]
    let text = "gt" as NSString
    let textSize = text.size(withAttributes: attrs)
    let x = (CGFloat(size) - textSize.width) / 2.0
    let y = (CGFloat(size) - textSize.height) / 2.0
    text.draw(at: NSPoint(x: x, y: y), withAttributes: attrs)

    img.unlockFocus()
    img.isTemplate = true
    return img
}

for (suffix, px) in [("", 16), ("@2x", 32)] {
    let img = render(size: px)
    guard let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else {
        print("Failed to render \(px)px")
        exit(1)
    }
    let path = "\(outputDir)/MenuBarIcon\(suffix).png"
    try png.write(to: URL(fileURLWithPath: path))
    print("Wrote \(path)")
}
