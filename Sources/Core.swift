import Foundation

enum DropConfig {
    static let hold: TimeInterval = 1.5
    static let holdHint = "Hold left click for \(hold) seconds"
    // Suppress click flashes without adding any time to the hold.
    static let ringDelay: TimeInterval = 0.18
    static let jitter: CGFloat = 9
}

struct Hold {
    private(set) var origin: CGPoint?
    private(set) var duration: TimeInterval = DropConfig.hold
    private var began = 0.0
    mutating func down(_ p: CGPoint, at t: TimeInterval, duration: TimeInterval = DropConfig.hold) {
        origin = p
        began = t
        self.duration = max(0.05, duration)
    }
    mutating func moved(_ p: CGPoint) {
        if let q = origin, hypot(p.x-q.x,p.y-q.y) > DropConfig.jitter { reset() }
    }
    func remaining(_ t: TimeInterval) -> TimeInterval {
        max(0, began + duration - t)
    }
    func progress(_ t: TimeInterval) -> Double? {
        let delay = min(DropConfig.ringDelay, duration * 0.25)
        guard origin != nil, t >= began + delay else { return nil }
        return min(1, (t - began) / duration)
    }
    func due(_ t: TimeInterval) -> Bool { origin != nil && remaining(t) == 0 }
    mutating func reset() { origin = nil }
}

enum FlickAction: Equatable {
    case none, polish, translate, hold, cancel
    var badge: String {
        switch self {
        case .none: return ""
        case .polish: return "↑ Polish"
        case .translate: return "→ Translate"
        case .hold: return "← Hold to click"
        case .cancel: return "↓ Release to cancel"
        }
    }
}

struct FlickDetector {
    static let enterDistance: CGFloat = 52
    static let exitDistance: CGFloat = 36
    private(set) var origin: CGPoint?
    private(set) var action: FlickAction = .none

    mutating func begin(at point: CGPoint) {
        origin = point
        action = .none
    }

    // Quartz screen coordinates: +X is right, -Y is up, +Y is down.
    @discardableResult
    mutating func update(to point: CGPoint) -> FlickAction {
        guard let origin else { return .none }
        let dx = point.x - origin.x
        let dyUp = origin.y - point.y
        let dist = hypot(dx, dyUp)
        if action == .none {
            guard dist >= Self.enterDistance else { return .none }
        } else if dist < Self.exitDistance {
            action = .none
            return .none
        }
        if abs(dyUp) >= abs(dx) {
            action = dyUp >= 0 ? .polish : .cancel
        } else {
            action = dx >= 0 ? .translate : .hold
        }
        return action
    }

    mutating func reset() {
        origin = nil
        action = .none
    }
}

struct HotkeyGesture {
    static let holdDelay: TimeInterval = 0.14
    static let doubleTapWindow: TimeInterval = 0.36
    static let maxTapDuration: TimeInterval = 0.28

    enum DownResult: Equatable {
        case arm(delay: TimeInterval)
        case doubleTapLock
    }

    private var downAt: TimeInterval?
    private var lastTapUp: TimeInterval?
    private var chorded = false

    mutating func keyDown(at t: TimeInterval) -> DownResult {
        if let last = lastTapUp, t - last <= Self.doubleTapWindow {
            lastTapUp = nil
            downAt = nil
            chorded = false
            return .doubleTapLock
        }
        downAt = t
        chorded = false
        return .arm(delay: Self.holdDelay)
    }

    mutating func cancelChord() {
        chorded = true
        downAt = nil
        lastTapUp = nil
    }

    func shouldTriggerHold(at t: TimeInterval) -> Bool {
        guard !chorded, let downAt else { return false }
        return t - downAt >= Self.holdDelay
    }

    mutating func keyUp(at t: TimeInterval, wasCapturing: Bool) {
        let start = downAt
        let wasChorded = chorded
        downAt = nil
        chorded = false
        if !wasCapturing && !wasChorded, let start, t - start <= Self.maxTapDuration {
            lastTapUp = t
        } else {
            lastTapUp = nil
        }
    }

    mutating func reset() {
        downAt = nil
        lastTapUp = nil
        chorded = false
    }
}

// SpeechTranscriber can revise the entire current phrase on every character.
struct Transcript {
    struct Part {
        var start: Double
        var end: Double
        var value: String
        var final: Bool
    }
    private var parts = [Part]()
    mutating func accept(start: Double, end: Double, value: String, final: Bool) {
        let e = max(end,start+0.0001)
        let overlaps: (Part)->Bool = { abs($0.start-start) < 0.00005 || ($0.start < e-0.00005 && $0.end > start+0.00005) }
        if !final && parts.contains(where: { $0.final && overlaps($0) }) { return }
        parts.removeAll(where: overlaps)
        parts.append(Part(start: start,end: e,value: value,final: final))
        parts.sort { $0.start < $1.start }
    }
    var text: String {
        parts.map(\.value).joined()
             .replacingOccurrences(of: #"[ \t]+([，。！？、：；）】])"#, with: "$1", options:.regularExpression)
             .trimmingCharacters(in:.whitespacesAndNewlines)
    }
}

// The up event ending dictation can never complete a paste click.
struct PasteClick {
    private var start: CGPoint?
    mutating func down(_ point: CGPoint) { start = point }
    mutating func move(_ point: CGPoint) {
        if let p = start, hypot(p.x-point.x,p.y-point.y) > 6 { start = nil }
    }
    mutating func up(_ point: CGPoint) -> CGPoint? {
        move(point)
        defer { start = nil }
        return start
    }
}

struct TranscriptHistory {
    private(set) var entries:[String] = []
    mutating func save(_ text:String) {
        guard !text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
        entries.removeAll { $0 == text }
        entries.insert(text,at:0)
        if entries.count > 10 { entries.removeLast() }
    }
    mutating func clear() { entries.removeAll() }
    static func title(_ text:String)->String {
        let line = text.split(whereSeparator:{ $0.isWhitespace }).joined(separator:" ")
        return String(line.prefix(32)) + (line.count > 32 ? "…" : "")
    }
}
