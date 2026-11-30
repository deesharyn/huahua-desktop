import AppKit

final class FoodBowlView:NSView {
    let images:[NSImage] // empty, full, half, quarter
    var remaining:Double=0 { didSet { needsDisplay=true } }
    var isBusy=false { didSet { toolTip=isBusy ? "花花正在吃饭，吃完后才能再次投放":"拖入一个文件：移入系统废纸篓并喂花花"; needsDisplay=true } }
    var onDrop:(([URL])->Void)?
    private var highlighted=false
    init(images:[NSImage]) {
        self.images=images; super.init(frame:.zero)
        registerForDraggedTypes([.fileURL]); toolTip="拖入一个文件：移入系统废纸篓并喂花花"
    }
    required init?(coder:NSCoder) { fatalError("init(coder:) unavailable") }
    override func isAccessibilityElement()->Bool { true }
    override func accessibilityRole()->NSAccessibility.Role? { .image }
    override func accessibilityLabel()->String? { "花花的猫碗，投放文件会移入系统废纸篓" }
    override func accessibilityValue()->Any? { isBusy ? "进食中，暂不接受文件":"空碗，可投放一个文件" }
    func drawFood(in rect:NSRect) {
        // Cross-fade adjacent food amounts to keep the depletion continuous.
        let r=min(1,max(0,remaining))
        let points:[(Double,Int)]=[(0,0),(0.25,3),(0.5,2),(1,1)]
        var lower=points[0],upper=points[1]
        for i in 0..<3 where r>=points[i].0 { lower=points[i]; upper=points[i+1] }
        let fraction=(r-lower.0)/(upper.0-lower.0)
        images[lower.1].draw(in:rect,from:.zero,operation:.sourceOver,fraction:1)
        if fraction>0 { images[upper.1].draw(in:rect,from:.zero,operation:.sourceOver,fraction:fraction) }
    }
    override func draw(_ dirtyRect:NSRect) {
        drawFood(in:bounds)
        if highlighted {
            NSColor.controlAccentColor.withAlphaComponent(0.7).setStroke()
            let ring=NSBezierPath(ovalIn:bounds.insetBy(dx:4,dy:4)); ring.lineWidth=3; ring.stroke()
        }
    }
    func drawForeground(over pet:PetView,context:CGContext) {
        guard let sourceWindow=window,let destinationWindow=pet.window else { return }
        let screenRect=sourceWindow.convertToScreen(convert(bounds,to:nil))
        let rect=pet.convert(destinationWindow.convertFromScreen(screenRect),from:nil)
        FeedingOcclusion.drawForeground(in:context,bowl:rect,pet:pet.bounds,feedingPosture:pet.animator.state == .eating || pet.animator.isTransitioning) { self.drawFood(in:rect) }
    }
    private func urls(_ sender:NSDraggingInfo)->[URL] {
        sender.draggingPasteboard.readObjects(forClasses:[NSURL.self],options:[.urlReadingFileURLsOnly:true]) as? [URL] ?? []
    }
    private func accepts(_ sender:NSDraggingInfo)->Bool {
        guard let destination=sender.draggingDestinationWindow,let ownWindow=window else { return false }
        let screenPoint=destination.convertPoint(toScreen:sender.draggingLocation)
        let point=convert(ownWindow.convertPoint(fromScreen:screenPoint),from:nil)
        return !isBusy && NSBezierPath(ovalIn:bounds.insetBy(dx:4,dy:3)).contains(point) && operation(sender) != [] && (try? TrashService.validate(urls(sender))) != nil
    }
    private func operation(_ sender:NSDraggingInfo)->NSDragOperation {
        let mask=sender.draggingSourceOperationMask
        if mask.contains(.move) { return .move }
        if mask.contains(.generic) { return .generic }
        if mask.contains(.copy) { return .copy }
        return []
    }
    override func draggingEntered(_ sender:NSDraggingInfo)->NSDragOperation { draggingUpdated(sender) }
    override func draggingUpdated(_ sender:NSDraggingInfo)->NSDragOperation {
        highlighted=accepts(sender); needsDisplay=true; return highlighted ? operation(sender):[]
    }
    override func draggingExited(_ sender:NSDraggingInfo?) { highlighted=false; needsDisplay=true }
    override func prepareForDragOperation(_ sender:NSDraggingInfo)->Bool { accepts(sender) }
    override func performDragOperation(_ sender:NSDraggingInfo)->Bool {
        guard accepts(sender) else { return false }
        highlighted=false; needsDisplay=true
        // Reserve synchronously, before the background filesystem work starts.
        isBusy=true; onDrop?(urls(sender)); return true
    }
}
