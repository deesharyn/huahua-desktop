import AppKit
import ServiceManagement
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = SettingsManager()
    let login = LoginItemManager()
    let monitor = InputActivityMonitor()
    var bowl: PetWindow!
    var bowlView: FoodBowlView!
    var feeding = FeedingSession()
    var feedingTimer: Timer?
    var lastFeedingTick = 0.0
    var bed: PetWindow!
    var draggingPet = false
    var panel: PetWindow!
    var petView: PetView!
    var animator: SpriteAnimator!
    var menuBar: MenuBarController!
    var machine = PetStateMachine()
    var animationTimer: Timer?
    var lastFrameTime = 0.0
    var rate = 0.0
    var suspended = false
    var visible = true { didSet { applySettings() } }
    var settingsWindow: NSWindow?
    var observerTokens:[NSObjectProtocol] = []
    var nextCurious = ProcessInfo.processInfo.systemUptime+25
    func applicationDidFinishLaunching(_ notification:Notification) {
        do {
            let pack = try PetResourcePack.load(directory:Bundle.main.resourceURL!)
            let sheet = try SpriteSheet(animationsDirectory:pack.animationsURL)
            animator = SpriteAnimator(sheet:sheet)
            panel = PetWindow(); panel.title = "花花"; petView = PetView(frame:panel.contentView!.bounds); petView.animator = animator
            petView.autoresizingMask = [.width,.height]; panel.contentView = petView
            petView.onClick = { [weak self] clicks in self?.interact(clicks > 1 ? .jumping:.greeting) }
            petView.onDragStart = { [weak self] in self?.draggingPet = true }
            petView.onDragMove = { [weak self] in self?.updateBedResidency(snap:false) }
            petView.onDragEnd = { [weak self] in
                self?.draggingPet = false; self?.updateBedResidency(snap:true); self?.savePosition()
            }
            petView.onMenu = { [weak self] event in guard let self else { return }; self.menuBar.rebuild(); NSMenu.popUpContextMenu(self.menuBar.menu,with:event,for:self.petView) }
            if let p = settings.origin { panel.setFrameOrigin(p) } else { resetPosition() }
            try createBed()
            try createBowl()
            menuBar = MenuBarController(app:self)
            monitor.onSample = { [weak self] snapshot in self?.update(snapshot) }
            monitor.start(); applySettings()
            let center = NSWorkspace.shared.notificationCenter
            for name in [NSWorkspace.willSleepNotification,NSWorkspace.sessionDidResignActiveNotification,NSWorkspace.screensDidSleepNotification] {
                observerTokens.append(center.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in self?.suspend() })
            }
            for name in [NSWorkspace.didWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification,NSWorkspace.screensDidWakeNotification] {
                observerTokens.append(center.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in self?.resume() })
            }
            observerTokens.append(NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main) { [weak self] _ in self?.bed.constrain(); self?.panel.constrain(); self?.layoutBowl(); self?.updateBedResidency(snap:true); self?.savePosition() })
            if CommandLine.arguments.contains("--login-test") {
                let service = SMAppService.mainApp
                let original = service.status
                var result = "初始状态：\(self.login.description)\n"
                if original == .enabled || original == .requiresApproval {
                    result += "保留已有登录项配置，不更改。\n"
                } else {
                    do {
                        try service.register()
                        result += "注册返回成功；当前状态：\(self.login.description)\n"
                        try service.unregister()
                        result += "已撤销测试注册。\n"
                    } catch { result += "系统返回：\(error)\n" }
                }
                try? result.write(toFile:ProcessInfo.processInfo.environment["HUAHUA_LOGIN_REPORT"] ?? "/tmp/huahua-login-test.txt",atomically:true,encoding:.utf8)
                print(result); NSApp.terminate(nil)
            }
            if CommandLine.arguments.contains("--feeding-check") { startFeedingIntegrationTest() }
            if CommandLine.arguments.contains("--smoke-test") {
                DispatchQueue.main.asyncAfter(deadline:.now()+2) { [weak self] in
                    guard let self else { return }
                    if CommandLine.arguments.contains("--bed-check") {
                        let originalFrame=self.panel.frame, originalMachine=self.machine
                        self.sendToBed()
                        let originalPetLevel=self.panel.level, originalBedLevel=self.bed.level, originalBowlLevel=self.bowl.level
                        for onTop in [false,true] {
                            let layers=PetLayerOrder.levels(onTop:onTop)
                            self.panel.level=layers.pet; self.bed.level=layers.bed; self.bowl.level=FeedingLayout.bowlLevel(petLevel:layers.pet)
                            for _ in 0..<3 {
                                self.bed.orderFrontRegardless(); self.bowl.orderFrontRegardless()
                                precondition(self.panel.level.rawValue > self.bed.level.rawValue)
                                let windows=CGWindowListCopyWindowInfo(.optionOnScreenOnly,kCGNullWindowID) as? [[String:Any]] ?? []
                                let ids=windows.compactMap { ($0[kCGWindowNumber as String] as? NSNumber)?.intValue }
                                precondition(ids.firstIndex(of:self.panel.windowNumber)! < ids.firstIndex(of:self.bed.windowNumber)!)
                                precondition(ids.firstIndex(of:self.panel.windowNumber)! < ids.firstIndex(of:self.bowl.windowNumber)!)
                            }
                        }
                        self.panel.level=originalPetLevel; self.bed.level=originalBedLevel; self.bowl.level=originalBowlLevel
                        print("PASS: pet stays above raised bed and bowl in both topmost modes")
                        precondition(self.machine.inBed && self.machine.state == .sleeping)
                        self.update(.init(keyboard:true,idle:0,rate:10))
                        self.interact(.greeting)
                        precondition(self.machine.state == .sleeping)
                        self.leaveBed()
                        precondition(!self.machine.inBed)
                        self.update(.init(keyboard:true,idle:0,rate:10))
                        precondition(self.machine.state == .typing)
                        self.panel.setFrame(originalFrame,display:true); self.machine=originalMachine
                        self.savePosition()
                        print("PASS: native-window bed entry, sleep lock, exit and typing recovery")
                    }
                    let text = "bundle=\(Bundle.main.bundleIdentifier ?? "nil")\ntransparent=\(!self.panel.isOpaque)\ncanBecomeKey=\(self.panel.canBecomeKey)\nframes=\(self.animator.sheet.frames.values.reduce(0) { $0+$1.count })\nloginStatus=\(self.login.description)\nvisible=\(self.panel.isVisible)\n"
                    if let path = ProcessInfo.processInfo.environment["HUAHUA_SMOKE_REPORT"] { try? text.write(toFile:path,atomically:true,encoding:.utf8) }
                    print(text); NSApp.terminate(nil)
                }
            }
        } catch { message("花花启动失败",error.localizedDescription); NSApp.terminate(nil) }
    }
    func applySettings() {
        guard panel != nil else { return }
        panel.setContentSize(NSSize(width:settings.size*256/192,height:settings.size*240/192)); panel.constrain()
        bed.setContentSize(NSSize(width:settings.size*1.7,height:settings.size*0.78)); bed.constrain()
        let layers = PetLayerOrder.levels(onTop:settings.onTop)
        bed.level = layers.bed
        bed.ignoresMouseEvents = settings.passThrough
        layoutBowl()
        bowl.level = FeedingLayout.bowlLevel(petLevel:layers.pet)
        // File drop stays available even when the pet is click-through.
        bowl.ignoresMouseEvents = false
        panel.level = layers.pet
        panel.ignoresMouseEvents = settings.passThrough
        if visible && !suspended { bed.orderFrontRegardless(); panel.orderFrontRegardless(); bowl.orderFrontRegardless() } else { bed.orderOut(nil); panel.orderOut(nil); bowl.orderOut(nil) }
        if !settings.sync && machine.state == .typing { machine.reset(); animator.setState(.idle) }
        if visible && !suspended { monitor.start() } else { monitor.stop() }
        updateBedResidency(snap:true)
        savePosition(); refreshTimer(); refreshFeedingTimer()
    }
    func resetPosition() {
        guard !machine.isEating,let area = NSScreen.main?.visibleFrame, panel != nil else { return }
        panel.setFrameOrigin(NSPoint(x:area.maxX-settings.size*256/192-24,y:area.minY+16))
        if bed != nil { resetBedPosition() }
        updateBedResidency(snap:false); savePosition()
    }
    func savePosition() {
        if panel != nil { settings.origin = panel.frame.origin }
        if bed != nil { settings.defaults.set(bed.frame.minX,forKey:"bedX"); settings.defaults.set(bed.frame.minY,forKey:"bedY") }
    }
    func createBed() throws {
        guard let url=Bundle.main.url(forResource:"cat-bed",withExtension:"png"),let image=NSImage(contentsOf:url) else { throw SpriteError.invalid("猫窝资源缺失") }
        bed=PetWindow(); bed.title="猫窝"
        let view=CatBedView(image:image); bed.contentView=view
        view.autoresizingMask=[.width,.height]
        bed.setContentSize(NSSize(width:settings.size*1.7,height:settings.size*0.78))
        if settings.defaults.object(forKey:"bedX") != nil {
            bed.setFrameOrigin(NSPoint(x:settings.defaults.double(forKey:"bedX"),y:settings.defaults.double(forKey:"bedY")))
        } else { resetBedPosition() }
        view.onMove = { [weak self] delta in
            guard let self else { return }
            if self.machine.inBed { self.panel.setFrameOrigin(NSPoint(x:self.panel.frame.minX+delta.x,y:self.panel.frame.minY+delta.y)) }
            else { self.updateBedResidency(snap:false) }
            self.layoutBowl()
        }
        view.onEnd = { [weak self] in self?.updateBedResidency(snap:true); self?.savePosition(); self?.panel.orderFrontRegardless() }
        view.onMenu = { [weak self, weak view] event in guard let self,let view else { return }; self.menuBar.rebuild(); NSMenu.popUpContextMenu(self.menuBar.menu,with:event,for:view) }
    }
    func resetBedPosition() {
        guard let area=NSScreen.main?.visibleFrame,bed != nil else { return }
        bed.setFrameOrigin(NSPoint(x:area.maxX-settings.size*256/192-bed.frame.width-50,y:area.minY+10)); bed.constrain(); layoutBowl()
    }
    func updateBedResidency(snap:Bool) {
        guard !machine.isEating,bed != nil,panel != nil else { return }
        let inside=CatBedGeometry.contains(CatBedGeometry.anchor(petFrame:panel.frame,size:settings.size),bed:bed.frame)
        machine.setInBed(inside)
        if inside && snap { panel.setFrameOrigin(CatBedGeometry.restingOrigin(bed:bed.frame,petSize:panel.frame.size,size:settings.size)) }
        if animator.state != machine.state { animator.setState(machine.state); petView.needsDisplay=true; refreshTimer() }
    }
    func sendToBed() {
        guard !machine.isEating else { return }
        panel.setFrameOrigin(CatBedGeometry.restingOrigin(bed:bed.frame,petSize:panel.frame.size,size:settings.size))
        updateBedResidency(snap:true); savePosition()
    }
    func leaveBed() {
        guard !machine.isEating else { return }
        guard let screen=NSScreen.screens.first(where:{$0.frame.intersects(bed.frame)}) else { return }
        let area=screen.visibleFrame
        let x=bed.frame.maxX+panel.frame.width<=area.maxX ? bed.frame.maxX+8 : bed.frame.minX-panel.frame.width-8
        panel.setFrameOrigin(NSPoint(x:x,y:bed.frame.minY)); panel.constrain()
        updateBedResidency(snap:false); savePosition()
    }
    func update(_ snapshot:ActivitySnapshot) {
        let now = ProcessInfo.processInfo.systemUptime
        rate = snapshot.rate
        machine.update(now:now,keyboard:snapshot.keyboard,idleSeconds:snapshot.idle,sync:settings.sync,sleepAfter:settings.sleepAfter)
        if machine.state == .idle && now > nextCurious { machine.interact(.curious,now:now,duration:1.5); nextCurious = now+Double.random(in:25...55) }
        if animator.state != machine.state { animator.setState(machine.state); petView.needsDisplay = true; refreshTimer() }
        if visible && animationTimer == nil && !suspended && !animator.finished { refreshTimer() }
    }
    func interact(_ state:PetState) {
        guard !machine.isEating else { return }
        machine.interact(state,now:ProcessInfo.processInfo.systemUptime,duration:state == .movingLeft || state == .movingRight ? 3:0.55+Double(AnimationSpec.all[state]!.count)/(AnimationSpec.all[state]!.fps*settings.speed)+0.15)
        animator.setState(machine.state); petView.needsDisplay = true; refreshTimer()
    }
    func refreshTimer() {
        animationTimer?.invalidate(); animationTimer = nil
        guard visible && !suspended && !animator.finished else { return }
        lastFrameTime = ProcessInfo.processInfo.systemUptime
        let interval = animator.isTransitioning || machine.state == .eating || machine.state == .typing || machine.state == .movingLeft || machine.state == .movingRight || machine.state == .jumping ? 1.0/60 : 1.0/30
        let timer = Timer(timeInterval:interval,repeats:true) { [weak self] _ in self?.animate() }
        timer.tolerance = interval*0.15; animationTimer = timer; RunLoop.main.add(timer,forMode:.common)
    }
    func animate() {
        let now = ProcessInfo.processInfo.systemUptime; let dt = min(0.25,now-lastFrameTime); lastFrameTime = now
        let typingSpeed = machine.state == .typing ? min(2,max(0.8,0.8+rate/8)):1
        if animator.advance(dt,speed:settings.speed*typingSpeed) { petView.needsDisplay = true }
        if !draggingPet && !machine.inBed && !animator.isTransitioning && (machine.state == .movingLeft || machine.state == .movingRight) {
            let direction = machine.state == .movingLeft ? -1.0:1.0
            panel.setFrameOrigin(NSPoint(x:panel.frame.minX+direction*dt*40,y:panel.frame.minY)); panel.constrain(); updateBedResidency(snap:true)
        }
        if animator.finished {
            if machine.completeInteraction() {
                animator.setState(.idle)
                petView.needsDisplay = true
                refreshTimer()
            } else { animationTimer?.invalidate(); animationTimer = nil }
        }
    }
    func suspend() { suspended = true; animationTimer?.invalidate(); animationTimer = nil; monitor.stop(); feedingTimer?.invalidate(); feedingTimer=nil; bed.orderOut(nil); panel.orderOut(nil); bowl.orderOut(nil); savePosition() }
    func resume() { suspended = false; machine.reset(); animator.setState(machine.state); monitor.start(); applySettings() }
    func applicationWillTerminate(_ notification:Notification) { savePosition(); monitor.stop(); animationTimer?.invalidate(); feedingTimer?.invalidate() }
    func message(_ title:String,_ text:String) { let alert = NSAlert(); alert.messageText = title; alert.informativeText = text; alert.runModal() }
    func showDiagnostic() {
        message("键盘同步检查", "已观察到全局键盘活动：\(monitor.observedKeyboard ? "是":"尚未观察到")\n\n请关闭此提示，在浏览器或其他软件中连续打字，观察花花是否敲键盘，停止后约 1.5 秒应恢复待机。\n\n应用只轮询系统活动计数和最近活动时间，不请求辅助功能或输入监控权限。如果实测无响应，请确认「键盘同步」已开启；系统安全输入模式或隐私限制可能影响结果。可检查「系统设置 → 隐私与安全性 → 输入监控」，本版本不会绕过限制或自动安装其他监听方式。")
    }
    func showSettings() {
        if let window = settingsWindow { NSApp.activate(ignoringOtherApps:true); window.makeKeyAndOrderFront(nil); return }
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:400,height:285),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        window.title = "花花设置"; window.isReleasedWhenClosed = false
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 14; stack.translatesAutoresizingMaskIntoConstraints = false
        window.contentView!.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo:window.contentView!.leadingAnchor,constant:24),stack.trailingAnchor.constraint(equalTo:window.contentView!.trailingAnchor,constant:-24),stack.topAnchor.constraint(equalTo:window.contentView!.topAnchor,constant:22)])
        for (title,key,value) in [("桌面置顶","top",settings.onTop),("鼠标穿透","pass",settings.passThrough),("键盘同步","sync",settings.sync)] {
            let button = NSButton(checkboxWithTitle:title,target:self,action:#selector(settingCheckbox(_:))); button.identifier = NSUserInterfaceItemIdentifier(key); button.state = value ? .on:.off; stack.addArrangedSubview(button)
        }
        let text = NSTextField(wrappingLabelWithString:"大小、动画速度与自动睡眠时间可在菜单栏调整。\n登录时启动：\(login.description)\n\n点击花花举爪，双击跳跃，拖动改变位置。\n所有处理均在本机完成，不读取输入内容。")
        text.font = .systemFont(ofSize:12); text.textColor = .secondaryLabelColor; stack.addArrangedSubview(text)
        settingsWindow = window; window.center(); NSApp.activate(ignoringOtherApps:true); window.makeKeyAndOrderFront(nil)
    }
    @objc func settingCheckbox(_ button:NSButton) {
        let value = button.state == .on
        switch button.identifier?.rawValue { case "top": settings.onTop = value; case "pass": settings.passThrough = value; case "sync": settings.sync = value; default:break }
        applySettings()
    }
}
