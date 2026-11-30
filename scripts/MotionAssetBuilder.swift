import AppKit
import ImageIO
import Vision
import CoreVideo

// Offline build-only optical-flow interpolation. No inference runs in the desktop app.
let width = 256, height = 240
func bitmap(_ image: CGImage) -> [UInt8] {
    let c = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(image,in:CGRect(x:0,y:0,width:width,height:height))
    return Array(UnsafeBufferPointer(start:c.data!.assumingMemoryBound(to:UInt8.self),count:width*height*4))
}
func cgImage(_ bytes:[UInt8]) -> CGImage {
    let provider = CGDataProvider(data:Data(bytes) as CFData)!
    return CGImage(width:width,height:height,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent)!
}
func load(_ path:String) -> CGImage {
    let source = CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil)!
    return CGImageSourceCreateImageAtIndex(source,0,nil)!
}
func save(_ image:CGImage,_ path:String) {
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(dest,image,nil); precondition(CGImageDestinationFinalize(dest))
}
func alphaBounds(_ image:CGImage) -> CGRect {
    let c = CGContext(data:nil,width:image.width,height:image.height,bitsPerComponent:8,bytesPerRow:image.width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height))
    let p=c.data!.assumingMemoryBound(to:UInt8.self)
    var x0=image.width, y0=image.height, x1=0, y1=0
    for y in 0..<image.height { for x in 0..<image.width where p[(y*image.width+x)*4+3] > 24 { x0=min(x0,x); y0=min(y0,y); x1=max(x1,x); y1=max(y1,y) } }
    return CGRect(x:x0,y:y0,width:x1-x0+1,height:y1-y0+1)
}
func normalize(_ image:CGImage, scale:Double, floor:Double? = nil, mirror:Bool = false) -> CGImage {
    let b=alphaBounds(image)
    let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high
    if mirror { c.translateBy(x:Double(width),y:0); c.scaleBy(x:-1,y:1) }
    let ground = floor ?? b.maxY
    c.draw(image,in:CGRect(x:Double(width)/2-b.midX*scale,y:18-(Double(image.height)-ground)*scale,width:Double(image.width)*scale,height:Double(image.height)*scale))
    return c.makeImage()!
}
func flow(_ from:CGImage,_ to:CGImage) throws -> [Float] {
    let request=VNGenerateOpticalFlowRequest(targetedCGImage:to,options:[:])
    request.computationAccuracy = .high
    request.revision = VNGenerateOpticalFlowRequestRevision1
    request.outputPixelFormat = kCVPixelFormatType_TwoComponent32Float
    try VNImageRequestHandler(cgImage:from,options:[:]).perform([request])
    guard let buffer=request.results?.first?.pixelBuffer else { fatalError("光流无输出") }
    CVPixelBufferLockBaseAddress(buffer,.readOnly); defer { CVPixelBufferUnlockBaseAddress(buffer,.readOnly) }
    let p=CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to:Float.self)
    let stride=CVPixelBufferGetBytesPerRow(buffer)/4
    var result=[Float](repeating:0,count:width*height*2)
    for y in 0..<height { for x in 0..<width { result[(y*width+x)*2]=p[y*stride+x*2]; result[(y*width+x)*2+1]=p[y*stride+x*2+1] } }
    return result
}
func tween(_ a:CGImage,_ b:CGImage,steps:Int) throws -> [CGImage] {
    let forward=try flow(a,b), backward=try flow(b,a)
    let aa=bitmap(a), bb=bitmap(b)
    func sample(_ data:[UInt8],_ x:Double,_ y:Double,_ channel:Int)->Double {
        guard x>=0,y>=0,x<Double(width-1),y<Double(height-1) else { return 0 }
        let ix=Int(x), iy=Int(y), fx=x-Double(ix), fy=y-Double(iy)
        return Double(data[(iy*width+ix)*4+channel])*(1-fx)*(1-fy)+Double(data[(iy*width+ix+1)*4+channel])*fx*(1-fy)+Double(data[((iy+1)*width+ix)*4+channel])*(1-fx)*fy+Double(data[((iy+1)*width+ix+1)*4+channel])*fx*fy
    }
    return (1..<steps).map { step in
        let t=Double(step)/Double(steps)
        var out=[UInt8](repeating:0,count:width*height*4)
        for y in 0..<height { for x in 0..<width {
            let i=y*width+x
            // Backward sampling both endpoints moves details, rather than superimposing poses.
            let ax=Double(x)+Double(backward[i*2])*t, ay=Double(y)+Double(backward[i*2+1])*t
            let bx=Double(x)+Double(forward[i*2])*(1-t), by=Double(y)+Double(forward[i*2+1])*(1-t)
            for channel in 0..<4 { out[i*4+channel]=UInt8(min(255,max(0,(sample(aa,ax,ay,channel)*(1-t)+sample(bb,bx,by,channel)*t).rounded()))) }
            if out[i*4+3]<5 { for channel in 0..<4 { out[i*4+channel]=0 } }
        } }
        return cgImage(out)
    }
}
#if !FEEDING_ASSETS
@main struct Builder {
 static func main() throws {
    let root=CommandLine.arguments[1]
    let output="\(root)/Resources/Animations"
    try FileManager.default.createDirectory(atPath:output,withIntermediateDirectories:true)
    let source=load("\(root)/Resources/spritesheet.png")
    let edited=load("\(root)/assets/edits/black-pads-v2.png")
    let supplement=load("\(root)/assets/edits/transitions-v2.png")
    var base:[PetState:[CGImage]]=[:]
    let scales:[Double]=[1,1.23,1.23,1,1.12,1.05,1,0.95,1]
    for state in PetState.allCases where state != .eating {
        let spec=AnimationSpec.all[state]!
        base[state]=(0..<spec.count).map { col in
            var tile=source.cropping(to:CGRect(x:col*192,y:spec.row*208,width:192,height:208))!
            if state == .greeting && col == 2 {
                let c=CGContext(data:nil,width:192,height:208,bitsPerComponent:8,bytesPerRow:768,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.draw(tile,in:CGRect(x:0,y:0,width:192,height:208))
                // Restrict the generated correction to the raised paw; every other source pixel stays intact.
                c.addEllipse(in:CGRect(x:74,y:208-116,width:29,height:36)); c.clip()
                c.draw(edited,in:CGRect(x:0,y:0,width:192,height:208)); tile=c.makeImage()!
                save(tile,"\(root)/Resources/black-paw-preview.png")
            }
            return normalize(tile,scale:scales[spec.row],floor:state == .jumping ? 194:nil)
        }
    }
    var manifest:[String:Any]=["version":2,"width":width,"height":height]
    var clips:[String:Any]=[:]
    func writeClip(_ name:String,_ keys:[CGImage],fps:Double,loops:Bool) throws {
        var frames:[CGImage]=[]
        for i in keys.indices {
            frames.append(keys[i])
            if i+1<keys.count || loops {
                let next=keys[(i+1)%keys.count]
                frames += try autoreleasepool { try tween(keys[i],next,steps:3) }
            }
        }
        // Compact tiled atlas per clip. No unused pixels are decoded as frames.
        let columns=min(8,frames.count), rows=(frames.count+columns-1)/columns
        let c=CGContext(data:nil,width:width*columns,height:height*rows,bitsPerComponent:8,bytesPerRow:width*columns*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        for (i,frame) in frames.enumerated() { c.draw(frame,in:CGRect(x:(i%columns)*width,y:(rows-1-i/columns)*height,width:width,height:height)) }
        save(c.makeImage()!,"\(output)/\(name).png")
        clips[name]=["file":"\(name).png","count":frames.count,"fps":fps*3,"loops":loops,"columns":columns]
        print("\(name): \(keys.count) 姿态 → \(frames.count) 帧，\(fps*3) fps")
    }
    for state in PetState.allCases where state != .eating { let spec=AnimationSpec.all[state]!; try writeClip(state.rawValue,base[state]!,fps:spec.fps,loops:spec.loops) }
    var paths:[String:[CGImage]]=[:]
    for row in 0..<4 {
        let tw=Double(supplement.width)/8, th=Double(supplement.height)/4
        let tiles=(0..<8).map { col in supplement.cropping(to:CGRect(x:Double(col)*tw,y:Double(row)*th,width:tw,height:th).integral)! }
        let gain=163/alphaBounds(tiles[0]).height
        let frames=tiles.map { normalize($0,scale:gain) }
        switch row {
        case 0:
            paths["idle-movingRight"]=[base[.idle]![0]]+Array(frames[1...6])+[base[.movingRight]![0]]
            let left=tiles.map { normalize($0,scale:gain,mirror:true) }
            paths["idle-movingLeft"]=[base[.idle]![0]]+Array(left[1...6])+[base[.movingLeft]![0]]
        case 1:
            paths["movingRight-idle"]=[base[.movingRight]![0]]+Array(frames[1...6])+[base[.idle]![0]]
            let left=tiles.map { normalize($0,scale:gain,mirror:true) }
            paths["movingLeft-idle"]=[base[.movingLeft]![0]]+Array(left[1...6])+[base[.idle]![0]]
        case 2:
            paths["idle-typing"]=[base[.idle]![0]]+Array(frames[1...6])+[base[.typing]![0]]
            paths["typing-idle"]=Array(paths["idle-typing"]!.reversed())
        default:
            paths["idle-sleeping"]=[base[.idle]![0]]+Array(frames[1...6])+[base[.sleeping]!.last!]
            paths["sleeping-idle"]=Array(paths["idle-sleeping"]!.reversed())
        }
    }
    paths["jumping-idle"]=[base[.jumping]!.last!,base[.jumping]![2],base[.jumping]![1],base[.idle]![0]]
    paths["greeting-idle"]=[base[.greeting]!.last!,base[.greeting]![1],base[.greeting]![0],base[.idle]![0]]
    for name in paths.keys.sorted() { try writeClip(name,paths[name]!,fps:name.contains("typing") ? 24:16,loops:false) }
    manifest["clips"]=clips
    try JSONSerialization.data(withJSONObject:manifest,options:[.prettyPrinted,.sortedKeys]).write(to:URL(fileURLWithPath:"\(output)/manifest.json"))
 }
}

#endif
