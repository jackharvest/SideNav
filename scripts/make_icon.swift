import Cocoa

let sizes = [16, 32, 128, 256, 512]
let iconsetPath = "icon.iconset"

try? FileManager.default.removeItem(atPath: iconsetPath)
try! FileManager.default.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

func renderIcon(pixelSize: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: pixelSize, height: pixelSize))
    image.lockFocus()

    let rect = NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize)
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: pixelSize * 0.22, yRadius: pixelSize * 0.22)
    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.20, green: 0.47, blue: 0.98, alpha: 1.0),
        NSColor(calibratedRed: 0.47, green: 0.24, blue: 0.88, alpha: 1.0)
    ])
    gradient?.draw(in: bgPath, angle: -90)

    let text = "\u{2194}" as NSString // ↔
    let font = NSFont.systemFont(ofSize: pixelSize * 0.52, weight: .heavy)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
    let textSize = text.size(withAttributes: attrs)
    let textRect = NSRect(
        x: (pixelSize - textSize.width) / 2,
        y: (pixelSize - textSize.height) / 2 - pixelSize * 0.03,
        width: textSize.width,
        height: textSize.height
    )
    text.draw(in: textRect, withAttributes: attrs)

    image.unlockFocus()
    return image
}

func savePNG(_ image: NSImage, to path: String) {
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let data = rep.representation(using: .png, properties: [:]) else {
        fatalError("Failed to encode PNG for \(path)")
    }
    FileManager.default.createFile(atPath: path, contents: data)
}

for size in sizes {
    savePNG(renderIcon(pixelSize: CGFloat(size)), to: "\(iconsetPath)/icon_\(size)x\(size).png")
    savePNG(renderIcon(pixelSize: CGFloat(size * 2)), to: "\(iconsetPath)/icon_\(size)x\(size)@2x.png")
}

print("Iconset written to \(iconsetPath)")
