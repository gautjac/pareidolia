#!/usr/bin/env swift

// Generates Pareidolia's app icon: a dusk-violet squircle with a soft mottled "texture"
// and a single moonlit-gold eye opening within it — the moment a face emerges from noise.
// The whole concept of the app in one glyph.
//
// Run from the project root: `swift scripts/make-icon.swift`
// Writes icon-1024.png into Pareidolia/Resources/Assets.xcassets/AppIcon.appiconset.

import AppKit
import CoreGraphics
import Foundation

// MARK: - Palette (matches Theme.swift)

let duskTop = CGColor(srgbRed: 0.149, green: 0.110, blue: 0.196, alpha: 1)   // dusk violet
let duskBot = CGColor(srgbRed: 0.063, green: 0.063, blue: 0.110, alpha: 1)   // near-night
let gold    = CGColor(srgbRed: 0.929, green: 0.776, blue: 0.435, alpha: 1)   // #EDC66F
let parch   = CGColor(srgbRed: 0.953, green: 0.929, blue: 0.871, alpha: 1)   // parchment
let mist    = CGColor(srgbRed: 0.953, green: 0.929, blue: 0.871, alpha: 0.10)

func renderIcon(pixelSize: Int) -> Data {
    let size = CGFloat(pixelSize)
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: pixelSize, height: pixelSize,
        bitsPerComponent: 8, bytesPerRow: 0, space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("CGContext init failed") }

    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    // Background squircle.
    let corner = size * 0.2237
    let bg = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
    ctx.saveGState()
    ctx.addPath(bg); ctx.clip()
    ctx.setFillColor(duskBot); ctx.fill(rect)
    if let grad = CGGradient(colorsSpace: cs, colors: [duskTop, duskBot] as CFArray, locations: [0, 1]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])
    }

    // Mottled "texture" — scattered faint blobs, like grain you might find a face in.
    var rng = SystemRandomNumberGenerator()
    for _ in 0..<70 {
        let r = CGFloat.random(in: size*0.01...size*0.06, using: &rng)
        let x = CGFloat.random(in: 0...size, using: &rng)
        let y = CGFloat.random(in: 0...size, using: &rng)
        ctx.setFillColor(mist)
        ctx.fillEllipse(in: CGRect(x: x-r, y: y-r, width: r*2, height: r*2))
    }

    // The eye of recognition — a lidded almond eye, parchment sclera, gold iris,
    // sitting just above center with a soft glow.
    let eyeCX = size * 0.5
    let eyeCY = size * 0.54
    let eyeW = size * 0.46
    let eyeH = size * 0.26

    // Almond shape: two arcs.
    let eye = CGMutablePath()
    eye.move(to: CGPoint(x: eyeCX - eyeW/2, y: eyeCY))
    eye.addQuadCurve(to: CGPoint(x: eyeCX + eyeW/2, y: eyeCY),
                     control: CGPoint(x: eyeCX, y: eyeCY + eyeH))
    eye.addQuadCurve(to: CGPoint(x: eyeCX - eyeW/2, y: eyeCY),
                     control: CGPoint(x: eyeCX, y: eyeCY - eyeH))
    eye.closeSubpath()

    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: size * 0.05, color: gold.copy(alpha: 0.5))
    ctx.addPath(eye); ctx.setFillColor(parch); ctx.fillPath()
    ctx.restoreGState()

    // Iris — gold, clipped to the eye.
    ctx.saveGState()
    ctx.addPath(eye); ctx.clip()
    let irisR = eyeH * 0.92
    let irisRect = CGRect(x: eyeCX - irisR, y: eyeCY - irisR, width: irisR*2, height: irisR*2)
    if let irisGrad = CGGradient(colorsSpace: cs,
                                 colors: [gold, CGColor(srgbRed: 0.72, green: 0.55, blue: 0.24, alpha: 1)] as CFArray,
                                 locations: [0, 1]) {
        ctx.drawRadialGradient(irisGrad,
                               startCenter: CGPoint(x: eyeCX, y: eyeCY), startRadius: 0,
                               endCenter: CGPoint(x: eyeCX, y: eyeCY), endRadius: irisR,
                               options: [])
    }
    // Pupil.
    ctx.setFillColor(duskBot)
    let pupilR = irisR * 0.42
    ctx.fillEllipse(in: CGRect(x: eyeCX - pupilR, y: eyeCY - pupilR, width: pupilR*2, height: pupilR*2))
    // Catchlight.
    ctx.setFillColor(parch)
    let glR = pupilR * 0.34
    ctx.fillEllipse(in: CGRect(x: eyeCX + pupilR*0.25, y: eyeCY + pupilR*0.3, width: glR*2, height: glR*2))
    ctx.restoreGState()

    // Eye outline stroke.
    ctx.addPath(eye)
    ctx.setStrokeColor(gold)
    ctx.setLineWidth(size * 0.012)
    ctx.strokePath()

    // A small sparkle at the lower-left, the "I see you" star.
    drawSparkle(ctx, center: CGPoint(x: size*0.27, y: size*0.30), radius: size*0.05, color: gold)

    ctx.restoreGState()

    guard let image = ctx.makeImage() else { fatalError("makeImage failed") }
    let rep = NSBitmapImageRep(cgImage: image)
    guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("PNG encode failed") }
    return png
}

func drawSparkle(_ ctx: CGContext, center c: CGPoint, radius r: CGFloat, color: CGColor) {
    let p = CGMutablePath()
    let inner = r * 0.28
    for i in 0..<8 {
        let angle = CGFloat(i) * .pi / 4
        let rad = (i % 2 == 0) ? r : inner
        let pt = CGPoint(x: c.x + cos(angle) * rad, y: c.y + sin(angle) * rad)
        if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
    }
    p.closeSubpath()
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: r * 0.6, color: color.copy(alpha: 0.6))
    ctx.addPath(p); ctx.setFillColor(color); ctx.fillPath()
    ctx.restoreGState()
}

// MARK: - Write

let fm = FileManager.default
let cwd = fm.currentDirectoryPath
let outDir = "\(cwd)/Pareidolia/Resources/Assets.xcassets/AppIcon.appiconset"
let outPath = "\(outDir)/icon-1024.png"
let data = renderIcon(pixelSize: 1024)
try! data.write(to: URL(fileURLWithPath: outPath))
print("Wrote \(outPath) (\(data.count) bytes)")
