import AppKit
import ImageIO
@main struct FeedingPreview {
 static func main() throws {
    let sheet=try SpriteSheet(animationsDirectory:URL(fileURLWithPath:"Resources/Animations"))
    let animator=SpriteAnimator(sheet:sheet)
    let bowlURL=URL(fileURLWithPath:"Resources/bowl-1.png")
    let source=CGImageSourceCreateWithURL(bowlURL as CFURL,nil)!,bowlImage=CGImageSourceCreateImageAtIndex(source,0,nil)!
    let size=144.0,bowl=CGRect(origin:CGPoint(x:230,y:28),size:FeedingLayout.bowlSize(petSize:144))
    let petSize=CGSize(width:size*256/192,height:size*240/192)
    let pet=CGRect(origin:FeedingLayout.petOrigin(bowl:bowl,petFrameSize:petSize,petSize:size),size:petSize)
    let url=URL(fileURLWithPath:"build/feeding-layout-preview.gif")
    let frameCount=210
    let destination=CGImageDestinationCreateWithURL(url as CFURL,"com.compuserve.gif" as CFString,frameCount,nil)!
    CGImageDestinationSetProperties(destination,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFLoopCount:0]] as CFDictionary)
    let contact=CGContext(data:nil,width:1440,height:500,bitsPerComponent:8,bytesPerRow:5760,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let sampleTimes=[0,22,40,75,128,155]
    var sample=0
    for i in 0..<frameCount {
        if i == 15 { animator.setState(.eating) }
        if i == 120 { animator.setState(.idle) }
        animator.advance(1.0/30,speed:1)
        let c=CGContext(data:nil,width:960,height:500,bitsPerComponent:8,bytesPerRow:3840,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.scaleBy(x:2,y:2);c.setFillColor(NSColor(calibratedWhite:0.2,alpha:1).cgColor);c.fill(CGRect(x:0,y:0,width:480,height:250))
        c.interpolationQuality = .high;c.draw(bowlImage,in:bowl);c.draw(animator.image,in:pet)
        FeedingOcclusion.drawForeground(in:c,bowl:bowl,pet:pet,feedingPosture:animator.state == .eating || animator.isTransitioning) { c.draw(bowlImage,in:bowl) }
        let frame=c.makeImage()!
        CGImageDestinationAddImage(destination,frame,[kCGImagePropertyGIFDictionary:[kCGImagePropertyGIFUnclampedDelayTime:1.0/30]] as CFDictionary)
        if sampleTimes.contains(i) {
            contact.draw(frame,in:CGRect(x:(sample%3)*480,y:(1-sample/3)*250,width:480,height:250));sample+=1
        }
    }
    let seated=CGContext(data:nil,width:800,height:520,bitsPerComponent:8,bytesPerRow:3200,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    seated.setFillColor(NSColor(calibratedRed:0.965,green:0.95,blue:0.925,alpha:1).cgColor)
    seated.fill(CGRect(x:0,y:0,width:800,height:520))
    seated.translateBy(x:50,y:40);seated.scaleBy(x:3,y:3)
    let seatedPet=CGRect(x:0,y:0,width:192,height:180)
    let seatedBowl=CGRect(x:110,y:-6,width:bowl.width,height:bowl.height)
    seated.interpolationQuality = .high
    seated.draw(bowlImage,in:seatedBowl);seated.draw(sheet.clip(.idle).images[0],in:seatedPet)
    FeedingOcclusion.drawForeground(in:seated,bowl:seatedBowl,pet:seatedPet,feedingPosture:false) { seated.draw(bowlImage,in:seatedBowl) }
    let closeup=CGImageDestinationCreateWithURL(URL(fileURLWithPath:"build/seated-occlusion.png") as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(closeup,seated.makeImage()!,nil);CGImageDestinationFinalize(closeup)
    precondition(CGImageDestinationFinalize(destination))
    let png=CGImageDestinationCreateWithURL(URL(fileURLWithPath:"build/feeding-layout-contact.png") as CFURL,"public.png" as CFString,1,nil)!
    CGImageDestinationAddImage(png,contact.makeImage()!,nil);CGImageDestinationFinalize(png)
    print(url.path)
 }
}
