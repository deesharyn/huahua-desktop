import AppKit

/// One compositing policy shared by the desktop view and exported previews.
/// The rear bowl/food is drawn first, then the pet, then this foreground lip.
enum FeedingOcclusion {
    static func nearPaw(in pet:CGRect,feedingPosture:Bool = true)->CGRect {
        if !feedingPosture { return CGRect(x:pet.minX+pet.width*146/256,y:pet.minY+pet.height*17/240,width:pet.width*44/256,height:pet.height*27/240) }
        return CGRect(x:pet.minX+pet.width*160/256,y:pet.minY+pet.height*17/240,
               width:pet.width*25/256,height:pet.height*9/240)
    }
    static func mouth(in pet:CGRect,feedingPosture:Bool = true)->CGRect {
        if !feedingPosture { return CGRect(x:pet.minX+pet.width*145/256,y:pet.minY+pet.height*78/240,width:pet.width*70/256,height:pet.height*120/240) }
        return CGRect(x:pet.minX+pet.width*160/256,y:pet.minY+pet.height*26/240,
               width:pet.width*39/256,height:pet.height*44/240)
    }
    static func drawForeground(in context:CGContext,bowl:CGRect,pet:CGRect,feedingPosture:Bool = true,paint:()->Void) {
        guard bowl.intersects(pet) else { return }
        context.saveGState();defer { context.restoreGState() }
        if !feedingPosture {
            // Seated paws are behind the entire bowl, not just its lower lip.
            // The seated face is above the bowl and needs no low muzzle cutout.
            context.clip(to:bowl)
            paint()
            return
        }
        let lip=CGMutablePath()
        lip.move(to:CGPoint(x:bowl.minX,y:bowl.minY));lip.addLine(to:CGPoint(x:bowl.maxX,y:bowl.minY))
        for step in stride(from:100,through:0,by:-1) {
            let u=Double(step)/100,dx=2*u-1
            lip.addLine(to:CGPoint(x:bowl.minX+bowl.width*u,y:bowl.minY+bowl.height*(0.46+0.26*dx*dx)))
        }
        lip.closeSubpath()
        // Extend only over the near paw, not the whole muzzle-height strip.
        let paw=nearPaw(in:pet,feedingPosture:feedingPosture).intersection(bowl)
        if !paw.isNull && !paw.isEmpty { lip.addRect(paw) }
        context.addPath(lip);context.clip(using:.winding)
        // Preserve the complete lower face throughout the eating cycle.
        context.addRect(pet.union(bowl).insetBy(dx:-1,dy:-1))
        context.addRect(mouth(in:pet,feedingPosture:feedingPosture));context.clip(using:.evenOdd)
        paint()
    }
}
