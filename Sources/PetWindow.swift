import AppKit
final class PetWindow: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    init() {
        super.init(contentRect:NSRect(x:0,y:0,width:144,height:156),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        isOpaque = false; backgroundColor = .clear; hasShadow = false
        hidesOnDeactivate = false; isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
        isMovableByWindowBackground = false
        animationBehavior = .none
    }
    func constrain() {
        let screens = NSScreen.screens
        guard let screen = screens.max(by:{ a,b in
            let ia = frame.intersection(a.visibleFrame); let ib = frame.intersection(b.visibleFrame)
            return (ia.isNull ? 0:ia.width*ia.height) < (ib.isNull ? 0:ib.width*ib.height)
        }) else { return }
        let area = screen.visibleFrame
        setFrameOrigin(NSPoint(x:min(max(frame.minX,area.minX),area.maxX-frame.width),y:min(max(frame.minY,area.minY),area.maxY-frame.height)))
    }
}
final class PetView: NSView {
    var animator: SpriteAnimator!
    weak var foodDropTarget:FoodBowlView? {
        didSet { registerForDraggedTypes([.fileURL]) }
    }
    override func draggingEntered(_ sender:NSDraggingInfo)->NSDragOperation { foodDropTarget?.draggingEntered(sender) ?? [] }
    override func draggingUpdated(_ sender:NSDraggingInfo)->NSDragOperation { foodDropTarget?.draggingUpdated(sender) ?? [] }
    override func draggingExited(_ sender:NSDraggingInfo?) { foodDropTarget?.draggingExited(sender) }
    override func prepareForDragOperation(_ sender:NSDraggingInfo)->Bool { foodDropTarget?.prepareForDragOperation(sender) ?? false }
    override func performDragOperation(_ sender:NSDraggingInfo)->Bool { foodDropTarget?.performDragOperation(sender) ?? false }
    var allowsDragging = true
    var onClick: ((Int)->Void)?
    var onDragStart: (()->Void)?
    var onDragMove: (()->Void)?
    var onDragEnd: (()->Void)?
    var onMenu: ((NSEvent)->Void)?
    private var startMouse = NSPoint.zero
    private var startOrigin = NSPoint.zero
    private var dragged = false
    override var acceptsFirstResponder: Bool { false }
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { "花花" }
    override func accessibilityValue() -> Any? {
        switch animator?.state {
        case .eating: return "吃猫粮"
        case .typing: return "敲键盘"
        case .sleeping: return "趴下休息"
        case .greeting: return "举爪"
        case .jumping: return "跳跃"
        case .curious: return "歪头观察"
        case .movingLeft: return "向左走"
        case .movingRight: return "向右走"
        case .waiting: return "等待"
        default: return "待机"
        }
    }
    override func accessibilityPerformPress() -> Bool { onClick?(1); return true }
    override func draw(_ dirtyRect:NSRect) {
        guard let animator, let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds); context.interpolationQuality = .high
        context.draw(animator.image,in:bounds)
        foodDropTarget?.drawForeground(over:self,context:context)
    }
    override func mouseDown(with event:NSEvent) { startMouse = NSEvent.mouseLocation; startOrigin = window!.frame.origin; dragged = false }
    override func mouseDragged(with event:NSEvent) {
        guard allowsDragging else { return }
        let mouse = NSEvent.mouseLocation
        if !dragged && hypot(mouse.x-startMouse.x,mouse.y-startMouse.y) > 3 { dragged = true; onDragStart?() }
        if dragged { window?.setFrameOrigin(NSPoint(x:startOrigin.x+mouse.x-startMouse.x,y:startOrigin.y+mouse.y-startMouse.y)); onDragMove?() }
    }
    override func mouseUp(with event:NSEvent) {
        if dragged { (window as? PetWindow)?.constrain(); onDragEnd?() } else { onClick?(event.clickCount) }
    }
    override func rightMouseDown(with event:NSEvent) { onMenu?(event) }
}
