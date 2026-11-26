import AppKit
let app = NSApplication.shared
let window = NSPanel(contentRect:NSRect(x:100,y:100,width:144,height:156),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
window.isOpaque = false
window.backgroundColor = .clear
print("AppKit 初始化通过，透明非激活窗口创建成功")
