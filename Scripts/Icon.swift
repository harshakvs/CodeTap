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
    ctx.move(to: CGPoint(x: 47, y: 41))
    ctx.addCurve(to: CGPoint(x: 24, y: 70), control1: .init(x: 31, y: 42), control2: .init(x: 25, y: 52))
    ctx.addCurve(to: CGPoint(x: 47, y: 41), control1: .init(x: 42, y: 69), control2: .init(x: 48, y: 57))
    ctx.fillPath()
    ctx.move(to: CGPoint(x: 52, y: 42))
    ctx.addCurve(to: CGPoint(x: 77, y: 78), control1: .init(x: 51, y: 63), control2: .init(x: 59, y: 76))
    ctx.addCurve(to: CGPoint(x: 52, y: 42), control1: .init(x: 77, y: 57), control2: .init(x: 70, y: 46))
    ctx.fillPath()
    for x in [31, 50, 69] {
        ctx.fillEllipse(in: .init(x: x - 5, y: 21, width: 10, height: 10))
    }
    let output = CGImageDestinationCreateWithURL(URL(fileURLWithPath: destination) as CFURL,
                                                 UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(output, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
}

for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let suffix = scale == 2 ? "@2x" : ""
        try render(size: size * scale, destination: ".build/CodeSprig.iconset/icon_\(size)x\(size)\(suffix).png")
    }
}
