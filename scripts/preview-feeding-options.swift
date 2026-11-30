import AppKit
import ImageIO

// Comparison-only renderer. Does not modify runtime placement, assets or window order.
@main struct FeedingOptionsPreview {
    static func main() throws {
        let sheet=try SpriteSheet(animationsDirectory:URL(fileURLWithPath:"Resources/Animations"))
        let cat=sheet.clip(.eating).images[9]
        let imageSource=CGImageSourceCreateWithURL(URL(fileURLWithPath:"Resources/bowl-1.png") as CFURL,nil)!
        let bowlImage=CGImageSourceCreateImageAtIndex(imageSource,0,nil)!
        let pet=CGRect(x:0,y:0,width:192,height:180)
        let size=FeedingLayout.bowlSize(petSize:144)
        let bowlSize=CGSize(width:size.width*0.9,height:size.height*0.9)
        precondition(abs(bowlSize.width-71.28)<0.001)
        let options:[(String,String,Double,Double,Bool)]=[
            ("A","碗整体在前 · 口鼻贴近碗内",112,-3,false),
            ("B","前后沿分层 · 浅探入",110,-1,true),
            ("C","前后沿分层 · 深探入",106,4,true),
            ("D","碗向右错开 · 口鼻接触左沿",117,-6,false)
        ]
        let colorSpace=CGColorSpaceCreateDeviceRGB()
        func context(_ w:Int,_ h:Int)->CGContext {
            CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:colorSpace,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        }
        func save(_ image:CGImage,_ path:String) {
            let destination=CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,"public.png" as CFString,1,nil)!
            CGImageDestinationAddImage(destination,image,nil);precondition(CGImageDestinationFinalize(destination))
        }
        let output="build/feeding-options"
        try FileManager.default.createDirectory(atPath:output,withIntermediateDirectories:true)
        let board=context(1600,920)
        for (index,option) in options.enumerated() {
            let (letter,title,x,y,split)=option
            let c=context(800,460)
            c.setFillColor(NSColor(calibratedRed:0.965,green:0.95,blue:0.925,alpha:1).cgColor)
            c.fill(CGRect(x:0,y:0,width:800,height:460))
            c.setStrokeColor(NSColor(calibratedWhite:0.83,alpha:1).cgColor);c.setLineWidth(1)
            c.stroke(CGRect(x:0.5,y:0.5,width:799,height:459))
            let previous=NSGraphicsContext.current
            NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:false)
            (letter+"  "+title).draw(at:NSPoint(x:32,y:409),withAttributes:[.font:NSFont.systemFont(ofSize:25,weight:.semibold),.foregroundColor:NSColor(calibratedWhite:0.18,alpha:1)])
            "同一帧花花 · 猫碗均比现版小 10%".draw(at:NSPoint(x:32,y:25),withAttributes:[.font:NSFont.systemFont(ofSize:18),.foregroundColor:NSColor.secondaryLabelColor])
            NSGraphicsContext.current=previous
            c.saveGState(); c.translateBy(x:-80,y:35);c.scaleBy(x:4,y:4);c.interpolationQuality = .high
            let bowl=CGRect(origin:CGPoint(x:x,y:y),size:bowlSize)
            if split {
                // Rear wall and food behind the cat, only the ceramic front lip in front.
                c.draw(bowlImage,in:bowl);c.draw(cat,in:pet)
                c.saveGState()
                let path=CGMutablePath();path.move(to:CGPoint(x:bowl.minX,y:bowl.minY))
                path.addLine(to:CGPoint(x:bowl.maxX,y:bowl.minY))
                for step in stride(from:100,through:0,by:-1) {
                    let u=Double(step)/100,dx=2*u-1
                    path.addLine(to:CGPoint(x:bowl.minX+bowl.width*u,y:bowl.minY+bowl.height*(0.46+0.26*dx*dx)))
                }
                path.closeSubpath();c.addPath(path);c.clip();c.draw(bowlImage,in:bowl);c.restoreGState()
            } else {
                c.draw(cat,in:pet);c.draw(bowlImage,in:bowl)
            }
            c.restoreGState()
            let image=c.makeImage()!
            save(image,"\(output)/\(letter).png")
            board.draw(image,in:CGRect(x:(index%2)*800,y:(1-index/2)*460,width:800,height:460))
        }
        save(board.makeImage()!,"\(output)/comparison.png")
        print("Rendered four layout-only options at 800×460, comparison 1600×920. Runtime unchanged.")
    }
}
