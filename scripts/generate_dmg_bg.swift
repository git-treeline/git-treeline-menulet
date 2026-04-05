#!/usr/bin/env swift
import Cocoa

let w: CGFloat = 660
let h: CGFloat = 400
let img = NSImage(size: NSSize(width: w, height: h))

img.lockFocus()

// White background
let bgRect = NSRect(x: 0, y: 0, width: w, height: h)
NSColor.white.setFill()
NSBezierPath.fill(bgRect)

let centerY: CGFloat = h - 170

// Dashed arrow between icon positions
let arrowGray = NSColor(white: 0.75, alpha: 1)
arrowGray.setStroke()

let arrowStartX: CGFloat = 260
let arrowEndX: CGFloat = 400

let arrow = NSBezierPath()
arrow.lineWidth = 2
let pattern: [CGFloat] = [8, 5]
arrow.setLineDash(pattern, count: 2, phase: 0)
arrow.move(to: NSPoint(x: arrowStartX, y: centerY))
arrow.line(to: NSPoint(x: arrowEndX - 2, y: centerY))
arrow.stroke()

// Solid arrowhead
arrowGray.setFill()
let head = NSBezierPath()
head.move(to: NSPoint(x: arrowEndX, y: centerY))
head.line(to: NSPoint(x: arrowEndX - 12, y: centerY + 7))
head.line(to: NSPoint(x: arrowEndX - 12, y: centerY - 7))
head.close()
head.fill()

// Custom folder icon at the Applications drop target
let folderX: CGFloat = 480
let folderW: CGFloat = 90
let folderH: CGFloat = 72
let folderOrigin = NSPoint(x: folderX - folderW / 2, y: centerY - folderH / 2)

let folderFill = NSColor(red: 0.38, green: 0.72, blue: 0.97, alpha: 1)
let folderDark = NSColor(red: 0.28, green: 0.62, blue: 0.90, alpha: 1)

let bodyRect = NSRect(x: folderOrigin.x, y: folderOrigin.y, width: folderW, height: folderH * 0.82)
let body = NSBezierPath(roundedRect: bodyRect, xRadius: 6, yRadius: 6)
folderFill.setFill()
body.fill()
folderDark.setStroke()
body.lineWidth = 1
body.stroke()

let tabW: CGFloat = folderW * 0.38
let tabH: CGFloat = folderH * 0.18
let tabRect = NSRect(x: folderOrigin.x + 6, y: folderOrigin.y + folderH * 0.82 - 1, width: tabW, height: tabH)
let tab = NSBezierPath(roundedRect: tabRect, xRadius: 3, yRadius: 3)
folderFill.setFill()
tab.fill()
folderDark.setStroke()
tab.lineWidth = 1
tab.stroke()

img.unlockFocus()

let tiff = img.tiffRepresentation!
let bmp = NSBitmapImageRep(data: tiff)!
let png = bmp.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("DMG background written to \(CommandLine.arguments[1])")
