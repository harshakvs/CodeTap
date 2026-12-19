import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

// Vector master, normalized to a 100-point canvas.
func render(size: Int, destination: String) throws {
    let rgb = CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: Double(size) / 100, y: Double(size) / 100)
    ctx.addPath(CGPath(roundedRect: CGRect(x: 7, y: 7, width: 86, height: 86),
                       cornerWidth: 20, cornerHeight: 20, transform: nil))
    ctx.clip()
    let colors = [CGColor(red: 0.14, green: 0.65, blue: 0.46, alpha: 1),
                  CGColor(red: 0.01, green: 0.26, blue: 0.23, alpha: 1)] as CFArray
    ctx.drawLinearGradient(CGGradient(colorsSpace: rgb, colors: colors, locations: [0,1])!,
                           start: .init(x: 13, y: 93), end: .init(x: 90, y: 8),
                           options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    for x in [27, 48, 69] {
        ctx.fillEllipse(in: .init(x: x - 6, y: 55, width: 12, height: 12))
    }
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.setLineWidth(5)
    ctx.setLineCap(.round)
    ctx.move(to: CGPoint(x: 26, y: 35))
    ctx.addLine(to: CGPoint(x: 47, y: 35))
    ctx.strokePath()
    ctx.move(to: CGPoint(x: 58, y: 48))
    ctx.addLine(to: CGPoint(x: 85, y: 37))
    ctx.addLine(to: CGPoint(x: 74, y: 33))
    ctx.addLine(to: CGPoint(x: 70, y: 21))
    ctx.closePath()
    ctx.fillPath()
    let output = CGImageDestinationCreateWithURL(URL(fileURLWithPath: destination) as CFURL,
                                                 UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(output, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
}

for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let suffix = scale == 2 ? "@2x" : ""
        try render(size: size * scale, destination: ".build/CodeTap.iconset/icon_\(size)x\(size)\(suffix).png")
    }
}
