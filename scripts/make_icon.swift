#!/usr/bin/env swift
// Draws Watch Relay's app icon as an Icon Composer document with one transparent layer per part, so the
// system can build the Liquid Glass, dark, tinted and clear looks. The iPhone, iPad and watch apps share it:
//
//   swift scripts/make_icon.swift      (from the repo root; writes AppIcon.icon)
//
// Layers, top to bottom: a round watch face, its strap, and the radio waves, on a blue gradient fill.
// The shapes are drawn here on purpose: Apple allows neither SF Symbols nor its own hardware in app icons.
// Preview a rendition with:
//
//   "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" \
//     AppIcon.icon --export-image --output-file icon.png --platform iOS --rendition Default \
//     --width 512 --height 512 --scale 1

import AppKit

let size = 1024.0
let center = NSPoint(x: size / 2, y: size / 2)

/// Runs `draw` on a transparent canvas with white as the color, and saves it as a layer.
func layer(_ name: String, draw: () -> Void) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSColor.white.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!
        .write(to: URL(filePath: "AppIcon.icon/Assets/\(name).png"))
}

func point(_ radius: Double, _ degrees: Double) -> NSPoint {
    NSPoint(x: center.x + radius * cos(degrees * .pi / 180), y: center.y + radius * sin(degrees * .pi / 180))
}

try? FileManager.default.removeItem(atPath: "AppIcon.icon/Assets")
try FileManager.default.createDirectory(atPath: "AppIcon.icon/Assets", withIntermediateDirectories: true)

try layer("face") {
    NSBezierPath(ovalIn: NSRect(x: center.x - 178, y: center.y - 178, width: 356, height: 356)).fill()
    // The hands are cut out, so the fill shows through.
    NSGraphicsContext.current!.compositingOperation = .clear
    let hands = NSBezierPath()
    hands.move(to: point(112, 90))
    hands.line(to: center)
    hands.line(to: point(84, -30))
    hands.lineWidth = 40
    hands.lineCapStyle = .round
    hands.lineJoinStyle = .round
    hands.stroke()
}

try layer("strap") {
    for side in [1.0, -1.0] {
        let strap = NSBezierPath()
        strap.move(to: NSPoint(x: center.x - 112, y: center.y + side * 110))
        strap.line(to: NSPoint(x: center.x - 82, y: center.y + side * 300))
        strap.line(to: NSPoint(x: center.x + 82, y: center.y + side * 300))
        strap.line(to: NSPoint(x: center.x + 112, y: center.y + side * 110))
        strap.close()
        strap.lineWidth = 36
        strap.lineJoinStyle = .round
        strap.fill()
        strap.stroke()
    }
    // Nothing behind the face, or it would show through the hands.
    NSGraphicsContext.current!.compositingOperation = .clear
    NSBezierPath(ovalIn: NSRect(x: center.x - 170, y: center.y - 170, width: 340, height: 340)).fill()
}

try layer("waves") {
    for radius in [262.0, 362.0] {
        for middle in [0.0, 180.0] {
            let wave = NSBezierPath()
            wave.appendArc(withCenter: center, radius: radius, startAngle: middle - 34, endAngle: middle + 34)
            wave.lineWidth = 46
            wave.lineCapStyle = .round
            wave.stroke()
        }
    }
}

let json = """
{
  "fill" : {
    "linear-gradient" : [
      "srgb:0.27451,0.60784,1.00000,1.00000",
      "srgb:0.07059,0.25098,0.78431,1.00000"
    ],
    "orientation" : {
      "start" : { "x" : 0.5, "y" : 0 },
      "stop" : { "x" : 0.5, "y" : 1 }
    }
  },
  "groups" : [
    {
      "layers" : [ { "image-name" : "face.png", "name" : "Face" } ],
      "name" : "Face",
      "shadow" : { "kind" : "neutral", "opacity" : 0.5 },
      "translucency" : { "enabled" : false, "value" : 0.5 }
    },
    {
      "layers" : [ { "image-name" : "strap.png", "name" : "Strap", "opacity" : 0.6 } ],
      "name" : "Strap",
      "shadow" : { "kind" : "neutral", "opacity" : 0.3 },
      "translucency" : { "enabled" : true, "value" : 0.4 }
    },
    {
      "layers" : [ { "image-name" : "waves.png", "name" : "Waves" } ],
      "name" : "Waves",
      "shadow" : { "kind" : "neutral", "opacity" : 0.4 },
      "translucency" : { "enabled" : true, "value" : 0.3 }
    }
  ],
  "supported-platforms" : {
    "circles" : [ "watchOS" ],
    "squares" : "shared"
  }
}

"""
try json.write(toFile: "AppIcon.icon/icon.json", atomically: true, encoding: .utf8)
