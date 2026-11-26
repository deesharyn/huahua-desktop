import AppKit
final class SettingsManager {
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults:["size":144.0,"onTop":true,"passThrough":false,"sync":true,"speed":1.0,"sleepAfter":60.0])
    }
    var size: Double { get { defaults.double(forKey:"size") } set { defaults.set(min(288,max(72,newValue)),forKey:"size") } }
    var onTop: Bool { get { defaults.bool(forKey:"onTop") } set { defaults.set(newValue,forKey:"onTop") } }
    var passThrough: Bool { get { defaults.bool(forKey:"passThrough") } set { defaults.set(newValue,forKey:"passThrough") } }
    var sync: Bool { get { defaults.bool(forKey:"sync") } set { defaults.set(newValue,forKey:"sync") } }
    var speed: Double { get { defaults.double(forKey:"speed") } set { defaults.set(min(2,max(0.5,newValue)),forKey:"speed") } }
    var sleepAfter: Double { get { defaults.double(forKey:"sleepAfter") } set { defaults.set(max(10,newValue),forKey:"sleepAfter") } }
    var origin: NSPoint? {
        get { guard defaults.object(forKey:"x") != nil else { return nil }; return NSPoint(x:defaults.double(forKey:"x"),y:defaults.double(forKey:"y")) }
        set { if let p = newValue { defaults.set(p.x,forKey:"x"); defaults.set(p.y,forKey:"y") } }
    }
}
