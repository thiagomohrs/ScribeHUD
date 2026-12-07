#!/usr/bin/env swift

import AppKit
import CoreGraphics
import Foundation

func renderIcon(size: Int) -> Data? {
    // Create bitmap image representation
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else {
        return nil
    }
    
    // Create graphics context
    guard let nsContext = NSGraphicsContext(bitmapImageRep: rep) else {
        return nil
    }
    
    let cgContext = nsContext.cgContext
    
    // Scale context to 1024x1024 for drawing
    let scaleFactor = CGFloat(size) / 1024.0
    cgContext.scaleBy(x: scaleFactor, y: scaleFactor)
    
    // Dark radial gradient
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let centerColor = CGColor(red: 32/255, green: 28/255, blue: 40/255, alpha: 1)
    let edgeColor = CGColor(red: 10/255, green: 9/255, blue: 14/255, alpha: 1)
    let gradient = CGGradient(colorsSpace: colorSpace, colors: [centerColor, edgeColor] as CFArray, locations: nil)
    
    // Draw background
    cgContext.saveGState()
    let path = CGPath(roundedRect: CGRect(x: 48, y: 48, width: 928, height: 928), cornerWidth: 210, cornerHeight: 210, transform: nil)
    cgContext.addPath(path)
    cgContext.clip()
    cgContext.drawRadialGradient(gradient!, startCenter: CGPoint(x: 512, y: 580), startRadius: 20, endCenter: CGPoint(x: 512, y: 512), endRadius: 560, options: [.drawsAfterEndLocation])
    cgContext.restoreGState()
    
    // Outer metallic gold border
    let outerBorderPath = CGPath(roundedRect: CGRect(x: 48, y: 48, width: 928, height: 928), cornerWidth: 210, cornerHeight: 210, transform: nil)
    cgContext.setLineWidth(24)
    cgContext.setStrokeColor(CGColor(red: 212/255, green: 161/255, blue: 72/255, alpha: 1))
    cgContext.setLineCap(.round)
    cgContext.addPath(outerBorderPath)
    cgContext.strokePath()
    
    // Inner border
    let innerRect = CGRect(x: 82, y: 82, width: 860, height: 860)
    let innerBorderPath = CGPath(roundedRect: innerRect, cornerWidth: 182, cornerHeight: 182, transform: nil)
    cgContext.setLineWidth(5)
    cgContext.setStrokeColor(CGColor(red: 122/255, green: 89/255, blue: 34/255, alpha: 1))
    cgContext.addPath(innerBorderPath)
    cgContext.strokePath()
    
    // Central radial glow
    let glowCenter = CGPoint(x: 512, y: 512)
    let glowRadius = CGFloat(320)
    cgContext.setBlendMode(.screen)
    let glowGradient = CGGradient(colorsSpace: colorSpace, colors: [CGColor(red: 1.0, green: 0.56, blue: 0.16, alpha: 0.38), CGColor(red: 1.0, green: 0.45, blue: 0.10, alpha: 0.0)] as CFArray, locations: [0.0, 1.0])
    cgContext.drawRadialGradient(glowGradient!, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: glowRadius, options: [])
    cgContext.setBlendMode(.normal)
    
    // Scribe quill / nib emblem centered at (512, 512)
    let quillPath = CGMutablePath()
    quillPath.move(to: CGPoint(x: 512, y: 195))
    quillPath.addLine(to: CGPoint(x: 610, y: 390))
    quillPath.addCurve(to: CGPoint(x: 530, y: 820), control1: CGPoint(x: 660, y: 540), control2: CGPoint(x: 615, y: 720))
    quillPath.addCurve(to: CGPoint(x: 414, y: 390), control1: CGPoint(x: 435, y: 710), control2: CGPoint(x: 375, y: 530))
    quillPath.closeSubpath()
    cgContext.setFillColor(CGColor(red: 243/255, green: 223/255, blue: 184/255, alpha: 0.96))
    cgContext.addPath(quillPath)
    cgContext.fillPath()

    // Nib center slit
    cgContext.setStrokeColor(CGColor(red: 18/255, green: 15/255, blue: 22/255, alpha: 0.9))
    cgContext.setLineWidth(10)
    cgContext.move(to: CGPoint(x: 512, y: 205))
    cgContext.addLine(to: CGPoint(x: 512, y: 420))
    cgContext.strokePath()

    // Glowing flame/rune diamond core
    let outerFlame = CGMutablePath()
    outerFlame.move(to: CGPoint(x: 512, y: 635))
    outerFlame.addLine(to: CGPoint(x: 590, y: 485))
    outerFlame.addLine(to: CGPoint(x: 512, y: 375))
    outerFlame.addLine(to: CGPoint(x: 434, y: 485))
    outerFlame.closeSubpath()
    cgContext.setFillColor(CGColor(red: 1.0, green: 0.54, blue: 0.17, alpha: 0.92))
    cgContext.addPath(outerFlame)
    cgContext.fillPath()

    let innerFlame = CGMutablePath()
    innerFlame.move(to: CGPoint(x: 512, y: 585))
    innerFlame.addLine(to: CGPoint(x: 554, y: 485))
    innerFlame.addLine(to: CGPoint(x: 512, y: 415))
    innerFlame.addLine(to: CGPoint(x: 470, y: 485))
    innerFlame.closeSubpath()
    cgContext.setFillColor(CGColor(red: 1.0, green: 0.87, blue: 0.47, alpha: 0.95))
    cgContext.addPath(innerFlame)
    cgContext.fillPath()
    
    // Restore context
    cgContext.restoreGState()
    
    return rep.representation(using: .png, properties: [:])
}

// Create iconset
let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("ScribeHUD.iconset")
try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

let sizes = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

for (size, filename) in sizes {
    if let data = renderIcon(size: size) {
        let iconPath = tempDir.appendingPathComponent(filename)
        try? data.write(to: iconPath, options: .atomic)
    }
}

// Create Resources folder if needed
let resourcesDir = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Resources")
try? FileManager.default.createDirectory(at: resourcesDir, withIntermediateDirectories: true)

// Convert iconset to icns
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", tempDir.path, "-o", resourcesDir.appendingPathComponent("AppIcon.icns").path]

let pipe = Pipe()
process.standardOutput = pipe
process.launch()

// Wait for completion and check exit status
process.waitUntilExit()
if process.terminationStatus == 0 {
    print("✓ AppIcon.icns created successfully.")
} else {
    print("✗ Failed to generate icns file.")
}

// Clean up
try? FileManager.default.removeItem(at: tempDir)
