import AppKit
import ServiceManagement
final class LoginItemManager {
    var enabled: Bool { SMAppService.mainApp.status == .enabled }
    var description: String {
        switch SMAppService.mainApp.status {
        case .enabled: return "已启用"
        case .requiresApproval: return "需要在系统设置中批准"
        case .notRegistered: return "未启用"
        case .notFound: return "系统未找到应用，请移至应用程序文件夹"
        @unknown default: return "未知状态"
        }
    }
    func toggle() {
        do {
            if enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() }
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            let alert = NSAlert(); alert.messageText = "登录时启动未能设置"
            alert.informativeText = "请将 Huahua.app 放到「应用程序」文件夹后重新打开，再试一次。当前为本地临时签名，系统可能拒绝注册。\n\(error.localizedDescription)\n没有创建任何后台脚本。"
            alert.runModal()
        }
    }
}
