import AppKit

extension AppDelegate {
    /// Explicit opt-in integration test; creates and recovers only its own fixtures.
    func startFeedingIntegrationTest() {
        let originalFrame=panel.frame, originalMachine=machine
        let directory=FileManager.default.temporaryDirectory.appendingPathComponent("HuahuaFeedingTest-\(UUID().uuidString)")
        do {
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            let first=directory.appendingPathComponent("disposable.txt"),second=directory.appendingPathComponent("untouched.txt")
            try Data("Huahua disposable integration fixture".utf8).write(to:first)
            try Data("Must remain untouched while busy".utf8).write(to:second)
            sendToBed()
            acceptFoodFile([first]) { result in
                do {
                    let trashed=try result.get()
                    precondition(!FileManager.default.fileExists(atPath:first.path))
                    precondition(FileManager.default.fileExists(atPath:trashed.path))
                    // Recover the test item immediately. No user's files are involved.
                    try FileManager.default.moveItem(at:trashed,to:first)
                    precondition(self.machine.state == .eating && !self.machine.inBed)
                    self.acceptFoodFile([second])
                    precondition(FileManager.default.fileExists(atPath:second.path))
                    self.update(.init(keyboard:true,idle:100,rate:20)); self.interact(.greeting)
                    precondition(self.machine.state == .eating)
                    print("PASS: real system Trash and recovery, sleeping pet starts eating, busy drop leaves file untouched")
                    DispatchQueue.main.asyncAfter(deadline:.now()+31) {
                        precondition(self.feeding.canAccept && self.bowlView.remaining == 0 && !self.bowlView.isBusy)
                        precondition(self.machine.state == .idle && !self.machine.inBed)
                        self.panel.setFrame(originalFrame,display:true); self.machine=originalMachine; self.savePosition()
                        try? FileManager.default.removeItem(at:directory)
                        print("PASS: real 30-second feeding timer, empty bowl unlock, seated recovery outside bed")
                        NSApp.terminate(nil)
                    }
                } catch {
                    self.panel.setFrame(originalFrame,display:true); self.machine=originalMachine; self.savePosition()
                    print("FAIL: feeding test: \(error)")
                    exit(1)
                }
            }
        } catch { print("FAIL: feeding fixture: \(error)"); exit(1) }
    }
}
