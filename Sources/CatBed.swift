import AppKit

/// Hit test the feet/ground anchor, not transparent padding or the cat's ears.
enum CatBedGeometry {
    static func anchor(petFrame: CGRect, size: Double) -> CGPoint {
        CGPoint(x:petFrame.midX,y:petFrame.minY+size*18/192)
    }
    static func contains(_ point:CGPoint, bed:CGRect) -> Bool {
        guard bed.width>0,bed.height>0 else { return false }
        let dx=(point.x-bed.midX)/(bed.width*0.34)
        let dy=(point.y-(bed.minY+bed.height*0.43))/(bed.height*0.25)
        return dx*dx+dy*dy<=1
    }
    static func restingOrigin(bed:CGRect,petSize:CGSize,size:Double) -> CGPoint {
        CGPoint(x:bed.midX-petSize.width/2,y:bed.minY+bed.height*0.43-size*18/192)
    }
}
final class CatBedView:NSView {
    let image:NSImage
    var onMove:((NSPoint)->Void)?
    var onEnd:(()->Void)?
    var onMenu:((NSEvent)->Void)?
    private var mouse=NSPoint.zero
    private var origin=NSPoint.zero
    init(image:NSImage) { self.image=image; super.init(frame:.zero) }
    required init?(coder:NSCoder) { fatalError("init(coder:) unavailable") }
    override func isAccessibilityElement()->Bool { true }
    override func accessibilityRole()->NSAccessibility.Role? { .image }
    override func accessibilityLabel()->String? { "花花的猫窝，拖动可以移动" }
    override func draw(_ dirtyRect:NSRect) { image.draw(in:bounds,from:.zero,operation:.sourceOver,fraction:1) }
    override func mouseDown(with event:NSEvent) { mouse=NSEvent.mouseLocation; origin=window!.frame.origin }
    override func mouseDragged(with event:NSEvent) {
        guard let window else { return }
        let p=NSEvent.mouseLocation, old=window.frame.origin
        window.setFrameOrigin(NSPoint(x:origin.x+p.x-mouse.x,y:origin.y+p.y-mouse.y))
        onMove?(NSPoint(x:window.frame.minX-old.x,y:window.frame.minY-old.y))
    }
    override func mouseUp(with event:NSEvent) {
        guard let window=window as? PetWindow else { return }
        let old=window.frame.origin; window.constrain()
        onMove?(NSPoint(x:window.frame.minX-old.x,y:window.frame.minY-old.y)); onEnd?()
    }
    override func rightMouseDown(with event:NSEvent) { onMenu?(event) }
}

/// Keep the pet in a strictly higher window layer than the bed, even when
/// AppKit raises the bed as a drag begins. The pet retains the user's chosen
/// topmost level; only the bed is placed one level below it.
enum PetLayerOrder {
    static func levels(onTop: Bool) -> (pet: NSWindow.Level, bed: NSWindow.Level) {
        let pet: NSWindow.Level = onTop ? .floating : .normal
        return (pet, NSWindow.Level(rawValue: pet.rawValue - 1))
    }
}
