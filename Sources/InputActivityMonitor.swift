import AppKit
import CoreGraphics
struct ActivitySnapshot { let keyboard: Bool; let idle: Double; let rate: Double }
final class InputActivityMonitor {
    private var estimator = ActivityEstimator()
    private var timer: Timer?
    private var lastIdle = 0.0
    private(set) var observedKeyboard = false
    var onSample: ((ActivitySnapshot)->Void)?
    func start() {
        stop(); estimator.reset()
        timer = Timer(timeInterval:0.125,repeats:true) { [weak self] _ in self?.sample() }
        timer!.tolerance = 0.025
        RunLoop.main.add(timer!,forMode:.common)
    }
    func stop() { timer?.invalidate(); timer = nil }
    private func sample() {
        let now = ProcessInfo.processInfo.systemUptime
        let count = CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)
        let changed = estimator.sample(count:count,now:now)
        let recent = CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:.keyDown)
        // Recent-event time also covers rapid autorepeat where counters may not advance.
        let keyboard = changed || (recent.isFinite && recent >= 0 && recent < 0.16)
        if keyboard { observedKeyboard = true }
        let any = CGEventType(rawValue:UInt32.max)!
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:any)
        lastIdle = idle.isFinite && idle >= 0 ? idle : 0
        onSample?(.init(keyboard:keyboard,idle:lastIdle,rate:estimator.rate))
    }
}
