import AppKit
import ImageIO
@main struct FeedingBuilder {
 static func clean(_ image:CGImage)->CGImage {
    var pixels=bitmap(image)
    for p in 0..<(width*height) {
        let a=pixels[p*4+3]
        if a<24 { for k in 0..<4 { pixels[p*4+k]=0 } }
        else { for k in 0..<3 { pixels[p*4+k]=min(pixels[p*4+k],a) } }
    }
    return cgImage(pixels)
 }
 static func main() throws {
    let root=CommandLine.arguments[1]
    let bowls=load("\(root)/assets/edits/food-bowls.png")
    for i in 0..<4 {
        let cell=bowls.cropping(to:CGRect(x:(i%2)*bowls.width/2,y:(i/2)*bowls.height/2,width:bowls.width/2,height:bowls.height/2))!
        let c=CGContext(data:nil,width:384,height:212,bitsPerComponent:8,bytesPerRow:1536,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high
        c.draw(cell.cropping(to:alphaBounds(cell))!,in:CGRect(x:6,y:6,width:372,height:200))
        save(c.makeImage()!,"\(root)/Resources/bowl-\(i).png")
    }
    let source=load("\(root)/assets/edits/feeding-sequence-v2.png")
    let tiles=(0..<16).map { i in source.cropping(to:CGRect(x:Double(i%8)*Double(source.width)/8,y:Double(i/8)*Double(source.height)/2,width:Double(source.width)/8,height:Double(source.height)/2).integral)! }
    let reference=alphaBounds(tiles[0])
    let idleAtlas=load("\(root)/Resources/Animations/idle.png")
    let idle=idleAtlas.cropping(to:CGRect(x:0,y:0,width:width,height:height))!
    // One transform for every pose, calibrated from the seated source frame.
    // Never scale/center each crouched frame using its changing bounding box.
    let scale=Double(alphaBounds(idle).height/reference.height)
    let dest=CGRect(x:Double(width)/2-Double(reference.midX)*scale,y:18-(Double(tiles[0].height)-Double(reference.maxY))*scale,width:Double(tiles[0].width)*scale,height:Double(tiles[0].height)*scale)
    let poses=tiles.map { tile -> CGImage in
        let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high; c.draw(tile,in:dest); return clean(c.makeImage()!)
    }
    let approachKeys=[idle]+Array(poses[1...7])
    // The loop starts at the exact last approach pose, so the join cannot pop.
    let eatingKeys=[poses[7]]+Array(poses[9...15])
    func interpolate(_ keys:[CGImage],loop:Bool) throws -> [CGImage] {
        var frames:[CGImage]=[]
        for i in keys.indices {
            frames.append(keys[i])
            if i+1<keys.count || loop { frames += try autoreleasepool { try tween(keys[i],keys[(i+1)%keys.count],steps:3).map { clean($0) } } }
        }
        return frames
    }
    let approach=try interpolate(approachKeys,loop:false)
    let eating=try interpolate(eatingKeys,loop:true)
    var entries:[String:Any]=[:]
    for (name,frames,fps,loop) in [("idle-eating",approach,30.0,false),("eating",eating,24.0,true),("eating-idle",Array(approach.reversed()),30.0,false)] {
        let columns=8,rows=(frames.count+columns-1)/columns
        let c=CGContext(data:nil,width:width*columns,height:height*rows,bitsPerComponent:8,bytesPerRow:width*columns*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        for (i,image) in frames.enumerated() { c.draw(image,in:CGRect(x:(i%columns)*width,y:(rows-1-i/columns)*height,width:width,height:height)) }
        save(c.makeImage()!,"\(root)/Resources/Animations/\(name).png")
        entries[name]=["file":"\(name).png","count":frames.count,"columns":columns,"fps":fps,"loops":loop]
    }
    try JSONSerialization.data(withJSONObject:entries,options:[.prettyPrinted,.sortedKeys]).write(to:URL(fileURLWithPath:"\(root)/Resources/feeding-clips.json"))
    let url=URL(fileURLWithPath:"\(root)/Resources/Animations/manifest.json")
    var manifest=try JSONSerialization.jsonObject(with:Data(contentsOf:url)) as! [String:Any]
    var clips=manifest["clips"] as! [String:Any]; clips.merge(entries) { _,new in new };manifest["clips"]=clips
    try JSONSerialization.data(withJSONObject:manifest,options:[.prettyPrinted,.sortedKeys]).write(to:url)
 }
}
