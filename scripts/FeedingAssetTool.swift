import AppKit
import ImageIO
@main struct FeedingBuilder {
 static func main() throws {
    let root=CommandLine.arguments[1]
    let bowls=load("\(root)/assets/edits/food-bowls.png")
    for i in 0..<4 {
        let cell=bowls.cropping(to:CGRect(x:(i%2)*bowls.width/2,y:(i/2)*bowls.height/2,width:bowls.width/2,height:bowls.height/2))!
        let bounds=alphaBounds(cell)
        let c=CGContext(data:nil,width:384,height:212,bitsPerComponent:8,bytesPerRow:1536,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high
        c.draw(cell.cropping(to:bounds)!,in:CGRect(x:6,y:6,width:372,height:200))
        save(c.makeImage()!,"\(root)/Resources/bowl-\(i).png")
    }
    let source=load("\(root)/assets/edits/eating.png")
    var keys:[CGImage]=[]
    for i in 0..<6 {
        let tile=source.cropping(to:CGRect(x:Double(i%3)*Double(source.width)/3,y:Double(i/3)*Double(source.height)/2,width:Double(source.width)/3,height:Double(source.height)/2).integral)!
        let b=alphaBounds(tile)
        let normalized=normalize(tile,scale:min(145/b.height,220/b.width))
        var pixels=bitmap(normalized)
        for p in 0..<(width*height) {
            let a=pixels[p*4+3]
            if a<24 { for k in 0..<4 { pixels[p*4+k]=0 } }
            else { for k in 0..<3 { pixels[p*4+k]=min(pixels[p*4+k],a) } }
        }
        keys.append(cgImage(pixels))
    }
    var frames:[CGImage]=[]
    for i in 0..<6 { frames.append(keys[i]); frames += try autoreleasepool { try tween(keys[i],keys[(i+1)%6],steps:3) } }
    let columns=6,rows=3
    let c=CGContext(data:nil,width:width*columns,height:height*rows,bitsPerComponent:8,bytesPerRow:width*columns*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    for (i,frame) in frames.enumerated() { c.draw(frame,in:CGRect(x:(i%columns)*width,y:(rows-1-i/columns)*height,width:width,height:height)) }
    save(c.makeImage()!,"\(root)/Resources/Animations/eating.png")
    let approachAtlas=load("\(root)/Resources/Animations/idle-typing.png")
    var approach=(0..<10).map { i in approachAtlas.cropping(to:CGRect(x:(i%8)*width,y:(i/8)*height,width:width,height:height))! }
    approach += try tween(approach.last!,keys[0],steps:3)
    approach.append(keys[0])
    for (name,sequence) in [("idle-eating",approach),("eating-idle",Array(approach.reversed()))] {
        let canvas=CGContext(data:nil,width:width*sequence.count,height:height,bitsPerComponent:8,bytesPerRow:width*sequence.count*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        for (i,image) in sequence.enumerated() { canvas.draw(image,in:CGRect(x:i*width,y:0,width:width,height:height)) }
        save(canvas.makeImage()!,"\(root)/Resources/Animations/\(name).png")
    }
    try patch(root)
 }
 static func patch(_ root:String) throws {
    let url=URL(fileURLWithPath:"\(root)/Resources/Animations/manifest.json")
    var m=try JSONSerialization.jsonObject(with:Data(contentsOf:url)) as! [String:Any]
    var clips=m["clips"] as! [String:Any]
    clips["eating"]=["file":"eating.png","count":18,"columns":6,"fps":18,"loops":true]
    for name in ["idle-eating","eating-idle"] { clips[name]=["file":"\(name).png","count":13,"columns":13,"fps":26,"loops":false] }
    m["clips"]=clips
    try JSONSerialization.data(withJSONObject:m,options:[.prettyPrinted,.sortedKeys]).write(to:url)
 }
}
