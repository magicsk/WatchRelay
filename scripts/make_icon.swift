#!/usr/bin/env swift
// Renders Watch Relay's app icon as an Icon Composer document with one transparent layer per part, so the
// system can build the Liquid Glass, dark, tinted and clear looks. The iPhone and watch apps share it:
//
//   swift scripts/make_icon.swift      (from the repo root; writes AppIcon.icon)
//
// Layers, top to bottom: the radio waves and the watch, both split out of the SF Symbol
// applewatch.radiowaves.left.and.right (its secondary and primary layers), on a blue gradient fill.
// Preview a rendition with:
//
//   "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" \
//     AppIcon.icon --export-image --output-file icon.png --platform iOS --rendition Default \
//     --width 512 --height 512 --scale 1

import AppKit

let size = 1024.0

/// Draws one layer of the symbol in white, the other layer clear, centered on a transparent canvas.
func render(_ name: String, palette: [NSColor]) throws {
    let config = NSImage.SymbolConfiguration(pointSize: 400, weight: .medium)
        .applying(NSImage.SymbolConfiguration(paletteColors: palette))
    let symbol = NSImage(systemSymbolName: "applewatch.radiowaves.left.and.right", accessibilityDescription: nil)!
        .withSymbolConfiguration(config)!
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let s = symbol.size, scale = 740 / max(s.width, s.height)
    let w = s.width * scale, h = s.height * scale
    symbol.draw(in: NSRect(x: (size - w) / 2, y: (size - h) / 2, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!
        .write(to: URL(filePath: "AppIcon.icon/Assets/\(name).png"))
}

try FileManager.default.createDirectory(atPath: "AppIcon.icon/Assets", withIntermediateDirectories: true)
try render("watch", palette: [.white, .clear])
try render("waves", palette: [.clear, .white])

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
      "layers" : [ { "image-name" : "waves.png", "name" : "Waves" } ],
      "name" : "Waves",
      "shadow" : { "kind" : "neutral", "opacity" : 0.4 },
      "translucency" : { "enabled" : true, "value" : 0.3 }
    },
    {
      "layers" : [ { "image-name" : "watch.png", "name" : "Watch" } ],
      "name" : "Watch",
      "shadow" : { "kind" : "neutral", "opacity" : 0.5 },
      "translucency" : { "enabled" : false, "value" : 0.5 }
    }
  ],
  "supported-platforms" : {
    "circles" : [ "watchOS" ],
    "squares" : "shared"
  }
}

"""
try json.write(toFile: "AppIcon.icon/icon.json", atomically: true, encoding: .utf8)
