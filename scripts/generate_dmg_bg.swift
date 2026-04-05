#!/usr/bin/env swift
import Cocoa

let w: CGFloat = 660
let h: CGFloat = 400
let img = NSImage(size: NSSize(width: w, height: h))

img.lockFocus()

// Dark background matching brand: #0d1117 → slightly lighter
let bgRect = NSRect(x: 0, y: 0, width: w, height: h)
let bgGrad = NSGradient(colors: [
    NSColor(red: 0x0d / 255.0, green: 0x11 / 255.0, blue: 0x17 / 255.0, alpha: 1),
    NSColor(red: 0x16 / 255.0, green: 0x1b / 255.0, blue: 0x22 / 255.0, alpha: 1),
])!
bgGrad.draw(in: bgRect, angle: 90)

// Green accent strip at bottom (#22c55e)
let green = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 1)
green.setFill()
NSBezierPath(rect: NSRect(x: 0, y: 0, width: w, height: 2)).fill()

let centerY: CGFloat = h - 170

// Dashed arrow between icon positions
let arrowColor = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 0.4)
arrowColor.setStroke()

let arrowStartX: CGFloat = 260
let arrowEndX: CGFloat = 400

let arrow = NSBezierPath()
arrow.lineWidth = 2.5
let pattern: [CGFloat] = [8, 5]
arrow.setLineDash(pattern, count: 2, phase: 0)
arrow.move(to: NSPoint(x: arrowStartX, y: centerY))
arrow.line(to: NSPoint(x: arrowEndX - 2, y: centerY))
arrow.stroke()

// Solid arrowhead
arrowColor.setFill()
let head = NSBezierPath()
head.move(to: NSPoint(x: arrowEndX, y: centerY))
head.line(to: NSPoint(x: arrowEndX - 12, y: centerY + 7))
head.line(to: NSPoint(x: arrowEndX - 12, y: centerY - 7))
head.close()
head.fill()

// Title
let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 17, weight: .semibold),
    .foregroundColor: NSColor(white: 0.85, alpha: 1),
]
let title = "Git Treeline" as NSString
let titleSize = title.size(withAttributes: titleAttrs)
title.draw(at: NSPoint(x: (w - titleSize.width) / 2, y: h - 48), withAttributes: titleAttrs)

// Draw a folder icon at the Applications drop target position (480, centerY)
// so there's always a visible target even if Finder doesn't resolve the symlink icon.
let folderX: CGFloat = 480
let folderW: CGFloat = 90
let folderH: CGFloat = 72
let folderOrigin = NSPoint(x: folderX - folderW / 2, y: centerY - folderH / 2)
let folderColor = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 0.25)
let folderStroke = NSColor(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0, alpha: 0.5)

// Folder body
let bodyRect = NSRect(x: folderOrigin.x, y: folderOrigin.y, width: folderW, height: folderH * 0.82)
let body = NSBezierPath(roundedRect: bodyRect, xRadius: 6, yRadius: 6)
folderColor.setFill()
body.fill()
folderStroke.setStroke()
body.lineWidth = 1.5
body.stroke()

// Folder tab
let tabW: CGFloat = folderW * 0.38
let tabH: CGFloat = folderH * 0.18
let tabRect = NSRect(x: folderOrigin.x + 6, y: folderOrigin.y + folderH * 0.82 - 1, width: tabW, height: tabH)
let tab = NSBezierPath(roundedRect: tabRect, xRadius: 3, yRadius: 3)
folderColor.setFill()
tab.fill()
folderStroke.setStroke()
tab.lineWidth = 1.5
tab.stroke()

// "Applications" label below
let appLabelAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 11, weight: .regular),
    .foregroundColor: NSColor(white: 0.55, alpha: 1),
]
let appLabel = "Applications" as NSString
let appLabelSize = appLabel.size(withAttributes: appLabelAttrs)
appLabel.draw(at: NSPoint(x: folderX - appLabelSize.width / 2, y: folderOrigin.y - 22), withAttributes: appLabelAttrs)

img.unlockFocus()

let tiff = img.tiffRepresentation!
let bmp = NSBitmapImageRep(data: tiff)!
let png = bmp.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("DMG background written to \(CommandLine.arguments[1])")
