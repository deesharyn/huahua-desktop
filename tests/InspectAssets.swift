import AppKit
import ImageIO
let url = URL(fileURLWithPath: CommandLine.arguments[1])
guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src,0,nil) else { fatalError("图像解码失败") }
print("尺寸 \(img.width)×\(img.height)，alpha=\(img.alphaInfo.rawValue)，图像数=\(CGImageSourceGetCount(src))")
let rep = NSBitmapImageRep(cgImage: img)
try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/spritesheet.png"))
