import CoreGraphics
import Foundation
print("只采样活动计数与时间，不读取键码。请在任意其他应用中打字；观察 12 秒。")
let start = ProcessInfo.processInfo.systemUptime
let initial = CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)
var previous = initial
var changes = 0
while ProcessInfo.processInfo.systemUptime-start < 12 {
 let c = CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)
 if c != previous { changes += 1; print("键盘活动增量=\(c &- previous)，距最近键盘输入=\(CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:.keyDown))"); previous = c }
 Thread.sleep(forTimeInterval:0.125)
}
print("观察结束：初始计数=\(initial)，最终计数=\(previous)，活动批次=\(changes)。零变化不能证明权限不足，需要人工实际输入验证。")
