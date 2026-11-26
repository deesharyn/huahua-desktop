import AppKit
import ImageIO
let root = URL(fileURLWithPath:CommandLine.arguments[1])
let src = CGImageSourceCreateWithURL(root.appendingPathComponent("assets/spritesheet.webp") as CFURL,nil)!
let image = CGImageSourceCreateImageAtIndex(src,0,nil)!
guard image.width == 1536 && image.height == 1872 else { fatalError("图集尺寸不匹配") }
let context = CGContext(data:nil,width:image.width,height:image.height,bitsPerComponent:8,bytesPerRow:image.width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
context.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height))
let bytes = context.data!.assumingMemoryBound(to:UInt8.self)
var counts:[Int] = []
for row in 0..<9 {
 var valid = 0
 for col in 0..<8 {
  var opaque = 0
  for y in row*208..<(row+1)*208 { for x in col*192..<(col+1)*192 { if bytes[(y*1536+x)*4+3] > 8 { opaque += 1 } } }
  if opaque > 100 { valid += 1 }
  print("row=\(row) col=\(col) alpha>8 pixels=\(opaque)")
 }
 counts.append(valid)
}
guard counts == [6,8,8,4,5,8,6,6,6] else { fatalError("有效帧映射不匹配：\(counts)") }
func png(_ image:CGImage,_ url:URL) throws {
 let dest = CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
 CGImageDestinationAddImage(dest,image,nil)
 guard CGImageDestinationFinalize(dest) else { fatalError("PNG 写入失败") }
}
try png(context.makeImage()!,root.appendingPathComponent("Resources/spritesheet.png"))
let cat = image.cropping(to:CGRect(x:0,y:0,width:192,height:208))!
// Native ICNS container with PNG representations; no asset catalogs or iconutil required.
var icns = Data("icns".utf8); icns.append(contentsOf:[0,0,0,0])
for (size,type) in [(16,"icp4"),(32,"icp5"),(64,"icp6"),(128,"ic07"),(256,"ic08"),(512,"ic09"),(1024,"ic10")] {
 let c = CGContext(data:nil,width:size,height:size,bitsPerComponent:8,bytesPerRow:size*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
 c.interpolationQuality = .high
 c.draw(cat,in:CGRect(x:Double(size)*0.08,y:Double(size)*0.04,width:Double(size)*0.84,height:Double(size)*0.91))
 let data = NSBitmapImageRep(cgImage:c.makeImage()!).representation(using:.png,properties:[:])!
 icns.append(Data(type.utf8)); var len = UInt32(data.count+8).bigEndian
 withUnsafeBytes(of:&len) { icns.append(contentsOf:$0) }; icns.append(data)
 if size == 32 { try png(c.makeImage()!,root.appendingPathComponent("Resources/MenuIcon.png")) }
}
var total = UInt32(icns.count).bigEndian
withUnsafeBytes(of:&total) { icns.replaceSubrange(4..<8,with:$0) }
try icns.write(to:root.appendingPathComponent("Resources/Huahua.icns"))
print("验证通过：57 个有效帧；透明 PNG、ICNS 和菜单栏图标已生成")
