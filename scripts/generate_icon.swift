#!/usr/bin/env swift
import Cocoa

let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))

img.lockFocus()

// macOS icon: full bleed with rounded corners (system applies squircle mask)
let bounds = NSRect(x: 0, y: 0, width: size, height: size)
let radius = size * 0.22
let shape = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
shape.addClip()

// Dark background matching website: #0d1117
NSColor(red: 0x0d / 255.0, green: 0x11 / 255.0, blue: 0x17 / 255.0, alpha: 1).setFill()
NSBezierPath.fill(bounds)

// Subtle gradient overlay for depth
let grad = NSGradient(colors: [
    NSColor(white: 1, alpha: 0.03),
    NSColor(white: 0, alpha: 0.05),
])!
grad.draw(in: bounds, angle: -45)

// "gt" text in green #22c55e, bold monospace, centered
let green = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 1)
let fontSize: CGFloat = size * 0.42
let font = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .bold)
let attrs: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: green,
]
let text = "gt" as NSString
let textSize = text.size(withAttributes: attrs)
let textOrigin = NSPoint(
    x: (size - textSize.width) / 2,
    y: (size - textSize.height) / 2
)
text.draw(at: textOrigin, withAttributes: attrs)

img.unlockFocus()

let tiff = img.tiffRepresentation!
let bmp = NSBitmapImageRep(data: tiff)!
let png = bmp.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("Icon written to \(CommandLine.arguments[1])")
