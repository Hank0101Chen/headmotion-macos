import CoreGraphics
import Foundation

enum CameraStyle: String, CaseIterable, Codable {
    case follow = "Follow"
    case turn = "Continuous"
    case hybrid = "Hybrid"

    var hint: String {
        switch self {
        case .follow: "Turn to look, then face forward to undo the movement. Recommended for ETS2."
        case .turn: "Hold your head off center to keep turning. Face forward to stop."
        case .hybrid: "Follow small movements and keep turning beyond 15°."
        }
    }
}

struct LookSettings: Equatable, Codable {
    var style = CameraStyle.follow
    var horizontal = 16.0
    var vertical = 12.0
    var deadZone = 2.0
    var flipX = false
    var flipY = false

    var valid: Bool {
        (1...60).contains(horizontal) && (1...60).contains(vertical) && (0...10).contains(deadZone)
    }
}

struct MouseDelta: Equatable {
    let x: Int64
    let y: Int64

    // Provide both the location and explicit relative values for captured cursors.
    func event(at origin: CGPoint, leftDown: Bool, rightDown: Bool) -> CGEvent? {
        let type: CGEventType = leftDown ? .leftMouseDragged : rightDown ? .rightMouseDragged : .mouseMoved
        let location = CGPoint(x: origin.x + CGFloat(x), y: origin.y + CGFloat(y))
        guard let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: location,
                                  mouseButton: rightDown && !leftDown ? .right : .left) else { return nil }
        event.setIntegerValueField(.mouseEventDeltaX, value: x)
        event.setIntegerValueField(.mouseEventDeltaY, value: y)
        return event
    }
}

// One session belongs to the foreground process selected with the global shortcut.
// Every output requires a fresh physical sample. There is no independent repeat timer.
struct MouseLook {
    static let timeout = 0.25
    private(set) var target: Int32?
    private var lastTime = 0.0
    private var neutral: SIMD2<Double>?
    private var previous = SIMD2<Double>.zero
    private var remainder = SIMD2<Double>.zero
    private var resetCounter: UInt8?

    mutating func arm(pid: Int32, now: Double) {
        self = MouseLook()
        target = pid
        lastTime = now
    }

    mutating func pause() { self = MouseLook() }

    mutating func validate(frontPID: Int32?, now: Double, allowed: Bool) -> Bool {
        guard allowed, let target, target == frontPID, now >= lastTime,
              now - lastTime <= Self.timeout else { pause(); return false }
        return true
    }

    mutating func sample(yaw: Double, pitch: Double, reset: UInt8, at time: Double,
                         settings: LookSettings) -> MouseDelta? {
        guard target != nil, time >= lastTime else { return nil }
        guard yaw.isFinite, pitch.isFinite, abs(yaw) <= 180.001, abs(pitch) <= 90.001,
              settings.valid, time - lastTime <= Self.timeout,
              resetCounter == nil || resetCounter == reset else { pause(); return nil }
        let dt = min(time - lastTime, 0.075)
        lastTime = time
        resetCounter = reset
        let angles = SIMD2(yaw, pitch)
        guard let neutral else { self.neutral = angles; return nil }

        let offset = angles - neutral
        let yawOffset = offset.x.remainder(dividingBy: 360)
        func outside(_ angle: Double) -> Double {
            let magnitude = max(abs(angle) - settings.deadZone, 0)
            return angle < 0 ? -magnitude : magnitude
        }
        let position = SIMD2(outside(yawOffset), outside(offset.y))
        let step = position - previous
        // Never turn a discontinuity or a sensor reset into a camera flick.
        guard abs(step.x) <= 45, abs(step.y) <= 45 else { pause(); return nil }
        previous = position

        func movement(_ value: Double, _ delta: Double) -> Double {
            switch settings.style {
            case .follow: return delta
            case .turn: return value * 3 * dt
            case .hybrid:
                let edge = max(0, abs(value) + settings.deadZone - 15)
                return delta + (value < 0 ? -edge : edge) * 3 * dt
            }
        }
        let gain = SIMD2(settings.flipX ? settings.horizontal : -settings.horizontal,
                         settings.flipY ? settings.vertical : -settings.vertical)
        let motion = SIMD2(movement(position.x, step.x), movement(position.y, step.y))
        let amount = motion * gain + remainder
        // Half-pixel ties must settle at zero when the head is held still.
        let rounded = amount.rounded(.toNearestOrEven)
        let pixels = SIMD2(min(600, max(-600, rounded.x)), min(600, max(-600, rounded.y)))
        // Preserve subpixel motion, but discard excess above the safety limit.
        remainder = amount - rounded
        if pixels == .zero { return nil }
        return MouseDelta(x: Int64(pixels.x), y: Int64(pixels.y))
    }
}
