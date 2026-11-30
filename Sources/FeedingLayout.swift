import AppKit

/// Shared coordinates for the desktop windows and visual regression previews.
enum FeedingLayout {
    static func bowlSize(petSize:Double)->NSSize {
        let width=petSize*0.495
        return NSSize(width:width,height:width*212/384)
    }
    static func bowlLevel(petLevel:NSWindow.Level)->NSWindow.Level {
        NSWindow.Level(rawValue:petLevel.rawValue-1)
    }
    static func petOrigin(bowl:NSRect,petFrameSize:NSSize,petSize:Double)->NSPoint {
        // Selected option E: the bowl sits at (110, -6) in a 144-point pet scene.
        let unit=petSize/144
        return NSPoint(x:bowl.minX-110*unit,y:bowl.minY+6*unit)
    }
}
