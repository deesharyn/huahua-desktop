import AppKit

extension AppDelegate {
    func createBowl() throws {
        let images=try (0..<4).map { index -> NSImage in
            guard let url=Bundle.main.url(forResource:"bowl-\(index)",withExtension:"png"),let image=NSImage(contentsOf:url) else { throw SpriteError.invalid("猫碗资源缺失") }
            return image
        }
        bowl=PetWindow(); bowl.title="猫碗 · 文件投放入口"
        bowlView=FoodBowlView(images:images); bowl.contentView=bowlView
        bowlView.autoresizingMask=[.width,.height]
        bowlView.onDrop = { [weak self] urls in self?.acceptFoodFile(urls) }
        petView.foodDropTarget=bowlView
        layoutBowl()
    }
    func layoutBowl() {
        guard bowl != nil,bed != nil else { return }
        bowl.setContentSize(FeedingLayout.bowlSize(petSize:settings.size))
        let screen=NSScreen.screens.first(where:{$0.frame.intersects(bed.frame)}) ?? NSScreen.main
        let area=screen?.visibleFrame ?? bed.frame
        let x=bed.frame.maxX+12+bowl.frame.width<=area.maxX ? bed.frame.maxX+12:bed.frame.minX-bowl.frame.width-12
        bowl.setFrameOrigin(NSPoint(x:x,y:bed.frame.minY)); bowl.constrain()
        if feeding.phase == .eating { positionForMeal() }
        petView.needsDisplay=true
    }
    func positionForMeal() {
        panel.setFrameOrigin(FeedingLayout.petOrigin(bowl:bowl.frame,petFrameSize:panel.frame.size,petSize:settings.size))
        panel.constrain()
    }
    func acceptFoodFile(_ urls:[URL], completion:((Result<URL,Error>)->Void)? = nil) {
        guard feeding.beginTransfer() else { return }
        bowlView.isBusy=true
        // Only file URLs and metadata reach this queue; file contents are never read.
        DispatchQueue.global(qos:.userInitiated).async { [weak self] in
            let result=Result { try TrashService.moveToTrash(urls) }
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .success:
                    self.feeding.transferCompleted(success:true)
                    self.machine.beginEating(); self.positionForMeal()
                    self.animator.setState(.eating); self.petView.allowsDragging=false
                    self.bowlView.remaining=1; self.petView.needsDisplay=true
                    self.savePosition(); self.refreshTimer(); self.refreshFeedingTimer()
                case .failure(let error):
                    self.feeding.transferCompleted(success:false)
                    self.bowlView.isBusy=false; self.bowlView.remaining=0
                    if completion == nil { self.message("文件未能移入废纸篓",error.localizedDescription+"\n没有执行永久删除，也没有开始投喂。") }
                }
                completion?(result)
            }
        }
    }
    func refreshFeedingTimer() {
        feedingTimer?.invalidate(); feedingTimer=nil
        lastFeedingTick=ProcessInfo.processInfo.systemUptime
        guard visible && !suspended && feeding.phase == .eating else { return }
        let timer=Timer(timeInterval:0.1,repeats:true) { [weak self] _ in
            guard let self else { return }
            let now=ProcessInfo.processInfo.systemUptime
            let elapsed=now-self.lastFeedingTick; self.lastFeedingTick=now
            if self.feeding.advance(elapsed) { self.finishMeal() }
            else { self.bowlView.remaining=self.feeding.remaining }
        }
        timer.tolerance=0.025; feedingTimer=timer; RunLoop.main.add(timer,forMode:.common)
    }
    func finishMeal() {
        feedingTimer?.invalidate(); feedingTimer=nil
        bowlView.remaining=0; bowlView.isBusy=false
        machine.finishEating(now:ProcessInfo.processInfo.systemUptime)
        petView.allowsDragging=true; animator.setState(.idle); petView.needsDisplay=true
        nextCurious=ProcessInfo.processInfo.systemUptime+25
        savePosition(); refreshTimer()
    }
}
