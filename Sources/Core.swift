import Foundation

enum PetState: String, CaseIterable { case idle, typing, sleeping, greeting, curious, jumping, movingLeft, movingRight, waiting, eating }
struct AnimationSpec {
    let row: Int; let count: Int; let fps: Double; let loops: Bool
    static let all: [PetState: AnimationSpec] = [
        .idle: .init(row:0,count:6,fps:4,loops:true), .movingRight:.init(row:1,count:8,fps:10,loops:true),
        .movingLeft:.init(row:2,count:8,fps:10,loops:true), .greeting:.init(row:3,count:4,fps:5,loops:false),
        .jumping:.init(row:4,count:5,fps:7,loops:false), .sleeping:.init(row:5,count:8,fps:3,loops:false),
        .waiting:.init(row:6,count:6,fps:4,loops:false), .typing:.init(row:7,count:6,fps:8,loops:true),
        .curious:.init(row:8,count:6,fps:5,loops:false)]
}
struct ActivityEstimator {
    private var previous: UInt32?
    private var previousTime: Double?
    private(set) var rate: Double = 0
    mutating func reset() { previous = nil; previousTime = nil; rate = 0 }
    mutating func sample(count: UInt32, now: Double) -> Bool {
        defer { previous = count; previousTime = now }
        guard let old = previous, let time = previousTime, now > time, now-time < 3 else { rate = 0; return false }
        // A reset or a wrap is a new baseline, never a burst of billions of keys.
        guard count >= old else { rate = 0; return false }
        let delta = count-old
        let instant = min(20, Double(delta)/(now-time))
        let weight = 1-exp(-(now-time)/0.45)
        rate += (instant-rate)*weight
        return delta > 0
    }
}
struct PetStateMachine {
    private(set) var state: PetState = .idle
    private(set) var lastKey: Double = -.infinity
    private(set) var inBed = false
    private(set) var isEating = false
    private var lastMealFinished: Double = -.infinity
    private var idleGraceUntil: Double = 0
    private var interactionUntil: Double = 0
    mutating func update(now: Double, keyboard: Bool, idleSeconds: Double, sync: Bool, sleepAfter: Double) {
        if isEating { state = .eating; return }
        if inBed { state = .sleeping; return }
        if now < idleGraceUntil { state = .idle; return }
        if keyboard && sync { lastKey = now; state = .typing; return }
        if sync && now-lastKey < 1.5 { state = .typing; return }
        if min(idleSeconds,now-lastMealFinished) >= sleepAfter { state = .sleeping; return }
        if state == .typing || state == .sleeping || now >= interactionUntil { state = .idle }
    }
    mutating func interact(_ next: PetState, now: Double, duration: Double) {
        guard !isEating && !inBed && state != .typing else { return }
        state = next; interactionUntil = now+duration
    }
    mutating func setInBed(_ value: Bool) {
        guard !isEating else { return }
        guard inBed != value else { return }
        inBed = value; lastKey = -.infinity; interactionUntil = 0
        state = value ? .sleeping:.idle
    }
    @discardableResult mutating func completeInteraction() -> Bool {
        guard !isEating, !inBed, [.greeting, .curious, .jumping, .waiting].contains(state) else { return false }
        state = .idle; interactionUntil = 0
        return true
    }
    mutating func beginEating() {
        isEating = true; inBed = false; lastKey = -.infinity; interactionUntil = 0; state = .eating
    }
    mutating func finishEating(now: Double) {
        isEating = false; inBed = false; lastKey = -.infinity; interactionUntil = 0
        state = .idle; idleGraceUntil = now+2; lastMealFinished = now
    }
    mutating func reset() { state = isEating ? .eating : inBed ? .sleeping:.idle; lastKey = -.infinity; interactionUntil = 0 }
}
