import AppKit
import ImageIO

enum SpriteError: LocalizedError {
    case invalid(String)
    var errorDescription: String? { if case let .invalid(s) = self { return s }; return nil }
}
struct SpriteClip {
    let images:[CGImage]
    let fps:Double
    let loops:Bool
}
private struct ClipManifest: Decodable {
    struct Entry: Decodable { let file:String; let count:Int; let fps:Double; let loops:Bool; let columns:Int }
    let version:Int; let width:Int; let height:Int; let clips:[String:Entry]
}
final class SpriteSheet {
    let frames:[PetState:[CGImage]]
    let clips:[String:SpriteClip]
    let canvasSize:CGSize
    convenience init(url:URL) throws {
        try self.init(animationsDirectory:url.deletingLastPathComponent().appendingPathComponent("Animations"))
    }
    init(animationsDirectory folder:URL) throws {
        func load(_ url:URL) throws -> CGImage {
            guard let src=CGImageSourceCreateWithURL(url as CFURL,nil),let image=CGImageSourceCreateImageAtIndex(src,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary) else { throw SpriteError.invalid("无法解码动画资源：\(url.lastPathComponent)") }
            return image
        }
        let manifest=try JSONDecoder().decode(ClipManifest.self,from:Data(contentsOf:folder.appendingPathComponent("manifest.json")))
        guard manifest.version == 2, manifest.width == 256, manifest.height == 240 else { throw SpriteError.invalid("动画清单版本或画布无效") }
        canvasSize=CGSize(width:manifest.width,height:manifest.height)
        var loaded:[String:SpriteClip]=[:]
        for (name,entry) in manifest.clips {
            guard entry.count>0, entry.count<=200,entry.fps>0,entry.fps<=120,entry.columns>0,entry.columns<=16,entry.file.lowercased().hasSuffix(".png"),!entry.file.contains("\\"),entry.file == URL(fileURLWithPath:entry.file).lastPathComponent else { throw SpriteError.invalid("动画清单无效") }
            let atlas=try load(folder.appendingPathComponent(entry.file))
            guard atlas.width == entry.columns*manifest.width, atlas.height == ((entry.count+entry.columns-1)/entry.columns)*manifest.height else { throw SpriteError.invalid("动画图集尺寸无效：\(name)") }
            let tiles=try (0..<entry.count).map { i -> CGImage in
                guard let tile=atlas.cropping(to:CGRect(x:(i%entry.columns)*manifest.width,y:(i/entry.columns)*manifest.height,width:manifest.width,height:manifest.height)) else { throw SpriteError.invalid("动画裁切失败") }
                return tile
            }
            loaded[name]=SpriteClip(images:tiles,fps:entry.fps,loops:entry.loops)
        }
        if loaded["eating"] == nil { loaded["eating"] = loaded["idle"] }
        var cache:[PetState:[CGImage]]=[:]
        for state in PetState.allCases {
            guard let clip=loaded[state.rawValue] else { throw SpriteError.invalid("缺少动作：\(state.rawValue)") }
            cache[state]=clip.images
        }
        clips=loaded; frames=cache
    }
    func clip(_ state:PetState)->SpriteClip { clips[state.rawValue]! }
    func transition(from:PetState,to:PetState)->SpriteClip? { clips["\(from.rawValue)-\(to.rawValue)"] }
}
final class SpriteAnimator {
    let sheet:SpriteSheet
    private(set) var state:PetState = .idle
    private(set) var index=0
    private var elapsed=0.0
    private var route:[SpriteClip]=[]
    private var transitioning=false
    private var clip:SpriteClip
    var image:CGImage { clip.images[index] }
    var isTransitioning:Bool { transitioning }
    init(sheet:SpriteSheet) { self.sheet=sheet; clip=sheet.clip(.idle) }
    func setState(_ next:PetState) {
        guard state != next else { return }
        let previous=state
        if previous == .eating && next == .idle && !transitioning,
           let exit=sheet.transition(from:.eating,to:.idle) {
            // Finish the current chew cycle before raising the head. The loop's
            // final in-between joins the exact first pose of the return clip.
            state=next; route=[exit]; transitioning=true
            return
        }
        // If interrupted, start with the exact currently displayed frame, never flash back to a pose.
        let displayed=image
        state=next; route=[]
        if let direct=sheet.transition(from:previous,to:next) { route=[direct] }
        else if previous != .idle && next != .idle {
            if let exit=sheet.transition(from:previous,to:.idle) { route.append(exit) }
            if let enter=sheet.transition(from:.idle,to:next) { route.append(enter) }
        }
        if !route.isEmpty {
            let first=route.removeFirst()
            // Preserve continuity when an input interrupts a transition or a stride mid-cycle.
            clip=SpriteClip(images:[displayed]+Array(first.images.dropFirst()),fps:first.fps,loops:false)
            transitioning=true
        } else { clip=sheet.clip(next); transitioning=false }
        index=0; elapsed=0
    }
    @discardableResult func advance(_ dt:Double,speed:Double)->Bool {
        guard !finished,dt.isFinite,speed.isFinite,dt>0 else { return false }
        // Posture changes have stable timing; typing cadence only affects the keyboard loop.
        elapsed += min(dt,0.25)*clip.fps*(transitioning ? 1:min(4,max(0.1,speed)))
        guard elapsed >= 1 else { return false }
        var steps=Int(elapsed); elapsed-=Double(steps)
        while steps>0 {
            steps-=1
            if index+1 < clip.images.count { index+=1 }
            else if transitioning {
                if !route.isEmpty { clip=route.removeFirst() }
                else { clip=sheet.clip(state); transitioning=false }
                index = !transitioning && state == .sleeping ? clip.images.count-1:0
            } else if clip.loops { index=0 }
            else { index=clip.images.count-1; elapsed=0; break }
        }
        return true
    }
    var finished:Bool { !transitioning && !clip.loops && index == clip.images.count-1 }
}
