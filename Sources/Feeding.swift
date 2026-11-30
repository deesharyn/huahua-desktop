import Foundation

struct FeedingSession {
    enum Phase { case empty, transferring, eating }
    private(set) var phase: Phase = .empty
    private(set) var elapsed: Double = 0
    let duration: Double = 30
    var canAccept: Bool { phase == .empty }
    var remaining: Double { phase == .eating ? max(0,1-elapsed/duration):0 }
    mutating func beginTransfer() -> Bool {
        guard canAccept else { return false }; phase = .transferring; return true
    }
    mutating func transferCompleted(success: Bool) {
        guard phase == .transferring else { return }
        phase = success ? .eating:.empty; elapsed = 0
    }
    @discardableResult mutating func advance(_ seconds: Double) -> Bool {
        guard phase == .eating, seconds.isFinite, seconds>0 else { return false }
        elapsed = min(duration,elapsed+seconds)
        if elapsed >= duration { phase = .empty; return true }
        return false
    }
}
struct TrashService {
    enum Failure: LocalizedError {
        case invalidFile
        var errorDescription: String? { "请投放一个本机普通文件；暂不支持文件夹、应用包、链接或多个文件。" }
    }
    static func validate(_ urls:[URL]) throws -> URL {
        guard urls.count == 1, let url=urls.first, url.isFileURL,
              url.host == nil || url.host == "" || url.host == "localhost" else { throw Failure.invalidFile }
        let values=try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.isPackageKey])
        guard values.isRegularFile == true,values.isSymbolicLink != true,values.isPackage != true else { throw Failure.invalidFile }
        return url
    }
    /// The system's recoverable Trash operation; never falls back to removal.
    @discardableResult static func moveToTrash(_ urls:[URL]) throws -> URL {
        let url=try validate(urls)
        var resultingURL:NSURL?
        try FileManager.default.trashItem(at:url,resultingItemURL:&resultingURL)
        return resultingURL as URL? ?? url
    }
}
