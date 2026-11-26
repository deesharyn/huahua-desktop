import AppKit
@main struct LiveActivityTest {
 static func main() {
  let monitor = InputActivityMonitor(); var machine = PetStateMachine()
  var sawTyping = false; var sawReturn = false
  monitor.onSample = { snapshot in
   machine.update(now:ProcessInfo.processInfo.systemUptime,keyboard:snapshot.keyboard,idleSeconds:snapshot.idle,sync:true,sleepAfter:60)
   if machine.state == .typing { sawTyping = true }
   if sawTyping && machine.state == .idle { sawReturn = true }
  }
  monitor.start()
  RunLoop.main.run(until:Date(timeIntervalSinceNow:45)); monitor.stop()
  let report = "真实会话活动验证（无键码或文本）：typingSeen=\(sawTyping), returnedToIdle=\(sawReturn)\n"
  print(report)
  try? report.write(toFile:"build/live-activity-report.txt",atomically:true,encoding:.utf8)
 }
}
