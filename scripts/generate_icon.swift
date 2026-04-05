#!/usr/bin/env swift
import Cocoa

let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))

img.lockFocus()

let bounds = NSRect(x: 0, y: 0, width: size, height: size)
let radius = size * 0.22
let shape = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
shape.addClip()

// Dark background: #0d1117
NSColor(red: 0x0d / 255.0, green: 0x11 / 255.0, blue: 0x17 / 255.0, alpha: 1).setFill()
NSBezierPath.fill(bounds)

// Subtle gradient overlay for depth
let grad = NSGradient(colors: [
    NSColor(white: 1, alpha: 0.03),
    NSColor(white: 0, alpha: 0.05),
])!
grad.draw(in: bounds, angle: -45)

// Branch symbol, tinted green
let green = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 1)
if let symbol = NSImage(systemSymbolName: "arrow.triangle.branch", accessibilityDescription: nil) {
    let config = NSImage.SymbolConfiguration(pointSize: size * 0.48, weight: .medium)
        .applying(NSImage.SymbolConfiguration(hierarchicalColor: green))
    let configured = symbol.withSymbolConfiguration(config)!
    let symSize = configured.size

    // Draw the symbol tinted green via compositing
    let tinted = NSImage(size: symSize)
    tinted.lockFocus()
    configured.draw(in: NSRect(origin: .zero, size: symSize))
    green.setFill()
    NSRect(origin: .zero, size: symSize).fill(using: .sourceAtop)
    tinted.unlockFocus()

    let origin = NSPoint(
        x: (size - symSize.width) / 2,
        y: (size - symSize.height) / 2
    )
    tinted.draw(in: NSRect(origin: origin, size: symSize))
}

img.unlockFocus()

let tiff = img.tiffRepresentation!
let bmp = NSBitmapImageRep(data: tiff)!
let png = bmp.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("Icon written to \(CommandLine.arguments[1])")
