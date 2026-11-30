import AppKit

/// Shared coordinates for the desktop windows and visual regression previews.
enum FeedingLayout {
    static func bowlSize(petSize:Double)->NSSize {
        let width=petSize*0.55
        return NSSize(width:width,height:width*212/384)
    }
    static func bowlLevel(petLevel:NSWindow.Level)->NSWindow.Level {
        NSWindow.Level(rawValue:petLevel.rawValue-1)
    }
    static func petOrigin(bowl:NSRect,petFrameSize:NSSize,petSize:Double)->NSPoint {
        // The muzzle is right of the body center. Feet stay near the bowl's base,
        // rather than lifting the entire cat onto the middle of the bowl.
        NSPoint(x:bowl.midX-petSize*52/192-petFrameSize.width/2,
                y:bowl.minY+bowl.height*0.18-petSize*18/192)
    }
}
