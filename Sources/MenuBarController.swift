import AppKit
final class MenuBarController: NSObject, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let menu = NSMenu()
    weak var app: AppDelegate?
    init(app:AppDelegate) {
        self.app = app; super.init(); menu.delegate = self; item.menu = menu
        if let icon = NSImage(contentsOf:Bundle.main.url(forResource:"MenuIcon",withExtension:"png")!) {
            icon.size = NSSize(width:22,height:22); item.button?.image = icon
        } else { item.button?.title = "花花" }
        item.button?.toolTip = "花花 · 桌面陪伴"
        rebuild()
    }
    func menuWillOpen(_ menu:NSMenu) { rebuild() }
    private func add(_ title:String,_ action:String,_ state:Bool? = nil,to targetMenu:NSMenu? = nil) {
        let i = NSMenuItem(title:title,action:#selector(performAction(_:)),keyEquivalent:"")
        i.target = self; i.representedObject = action
        if let state { i.state = state ? .on:.off }
        (targetMenu ?? menu).addItem(i)
    }
    func rebuild() {
        guard let app else { return }; let s = app.settings; menu.removeAllItems()
        let header = NSMenuItem(title:"花花 · Huahua Desktop",action:nil,keyEquivalent:""); header.isEnabled = false; menu.addItem(header)
        add(app.visible ? "隐藏花花":"显示花花","visible")
        add("桌面置顶","top",s.onTop); add("鼠标穿透（可在此关闭）","pass",s.passThrough); add("键盘同步","sync",s.sync)
        for (title,values,prefix,current) in [("宠物大小",[96.0,144,192,240],"size",s.size),("动画速度",[0.5,1,1.5,2],"speed",s.speed),("自动睡眠",[30.0,60,120,300],"sleep",s.sleepAfter)] {
            let parent = NSMenuItem(title:title,action:nil,keyEquivalent:""); let sub = NSMenu(); parent.submenu = sub; menu.addItem(parent)
            for value in values {
                let label = prefix == "size" ? "\(Int(value)) 像素" : prefix == "sleep" ? "\(Int(value)) 秒" : "\(value) 倍"
                add(label,"\(prefix):\(value)",abs(value-current)<0.01,to:sub)
            }
        }
        let actionMenu = NSMenu(); let actions = NSMenuItem(title:"和花花互动",action:nil,keyEquivalent:""); actions.submenu = actionMenu; menu.addItem(actions)
        for (title,state) in [("举爪",PetState.greeting),("跳一下",.jumping),("歪头看看",.curious),("向左走",.movingLeft),("向右走",.movingRight),("等一等",.waiting)] { add(title,"act:\(state.rawValue)",to:actionMenu) }
        add(app.machine.inBed ? "抱出猫窝":"送花花回猫窝",app.machine.inBed ? "leaveBed":"bed"); add("重置猫窝位置","resetBed"); add("重置到右下角","reset"); add("登录时启动","login",app.login.enabled)
        menu.addItem(.separator()); add("设置…","settings"); add("键盘同步检查…","diagnostic"); add("关于花花…","about"); add("退出花花","quit")
    }
    @objc private func performAction(_ sender:NSMenuItem) {
        guard let app, let action = sender.representedObject as? String else { return }
        let parts = action.split(separator:":").map(String.init)
        switch parts[0] {
        case "visible": app.visible.toggle()
        case "top": app.settings.onTop.toggle()
        case "pass": app.settings.passThrough.toggle()
        case "sync": app.settings.sync.toggle()
        case "size": app.settings.size = Double(parts[1])!
        case "speed": app.settings.speed = Double(parts[1])!
        case "sleep": app.settings.sleepAfter = Double(parts[1])!
        case "bed": app.sendToBed()
        case "leaveBed": app.leaveBed()
        case "resetBed": app.resetBedPosition()
        case "reset": app.resetPosition()
        case "login": app.login.toggle()
        case "act": app.interact(PetState(rawValue:parts[1])!)
        case "settings": app.showSettings()
        case "diagnostic": app.showDiagnostic()
        case "about": app.message("花花 · Huahua Desktop","以你的花花原始素材制作。完全本地运行。\n只查询键盘活动计数和最近输入时间，不读取字符、键码或文本，不记录输入历史，不联网。")
        case "quit": NSApp.terminate(nil)
        default: break
        }
        app.applySettings(); rebuild()
    }
}
