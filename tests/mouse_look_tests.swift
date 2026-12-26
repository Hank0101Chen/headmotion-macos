import CoreGraphics
import Foundation

// Create, but never post, Quartz events. No Accessibility grant needed.
@main
struct MouseLookTests {
    static func main() {
        var camera = MouseLook()
        var settings = LookSettings(horizontal: 10, vertical: 5, deadZone: 2)
        var now = 1.0
        func tick(_ x: Double, _ y: Double = 0, dt: Double = 0.04, reset: UInt8 = 0) -> MouseDelta? {
            now += dt
            return camera.sample(yaw: x, pitch: y, reset: reset, at: now, settings: settings)
        }
        func arm(_ x: Double = 0, _ y: Double = 0) {
            camera.arm(pid: 42, now: now)
            precondition(tick(x, y) == nil)
        }

        precondition(tick(20) == nil)
        arm(12, -4)
        precondition(tick(13, -6) == nil)
        precondition(tick(22, 1) == MouseDelta(x: -80, y: -15))
        precondition(tick(22, 1) == nil)
        precondition(tick(12, -4) == MouseDelta(x: 80, y: 15))
        arm(179)
        precondition(tick(-177) == MouseDelta(x: -20, y: 0))
        precondition(tick(179) == MouseDelta(x: 20, y: 0))
        settings.flipX = true
        settings.flipY = true
        arm()
        precondition(tick(6, -6) == MouseDelta(x: 40, y: -20))
        arm()
        var sum: Int64 = 0
        for n in 1...50 { sum += tick(2 + 0.01 * Double(n))?.x ?? 0 }
        precondition(sum == 5)
        arm()
        _ = tick(2.25)
        for _ in 0..<20 { precondition(tick(2.25) == nil) }
        settings.style = .turn
        func turn(steps: Int) -> Int64 {
            arm()
            var result: Int64 = 0
            for _ in 1...steps { result += tick(12, dt: 1.0 / Double(steps))?.x ?? 0 }
            precondition(tick(0) == nil)
            return result
        }
        precondition(turn(steps: 25) == 300 && turn(steps: 100) == 300)
        settings.style = .hybrid
        arm()
        precondition(tick(12)?.x == 100 && tick(12) == nil)
        precondition(tick(20)?.x == 86 && tick(20)?.x == 6)

        precondition(!camera.validate(frontPID: 7, now: now, allowed: true))
        precondition(tick(20) == nil && camera.target == nil)
        arm()
        precondition(!camera.validate(frontPID: 42, now: now, allowed: false))
        arm()
        precondition(camera.validate(frontPID: 42, now: now, allowed: true))
        precondition(!camera.validate(frontPID: 42, now: now + 0.3, allowed: true))
        arm()
        precondition(tick(12, dt: 0.4) == nil && camera.target == nil)
        arm()
        precondition(tick(12, reset: 1) == nil && camera.target == nil)
        arm()
        precondition(tick(120) == nil && camera.target == nil)
        arm()
        precondition(tick(.nan) == nil && camera.target == nil)
        arm()
        settings.horizontal = 60
        precondition(tick(40)?.x == 600)
        settings.horizontal = .infinity
        precondition(tick(40) == nil && camera.target == nil)

        let delta = MouseDelta(x: 18, y: -7)
        let event = delta.event(at: CGPoint(x: -80, y: 48), leftDown: false, rightDown: false)
        precondition(event?.type == .mouseMoved)
        precondition(event?.location == CGPoint(x: -62, y: 41))
        precondition(event?.getIntegerValueField(.mouseEventDeltaX) == 18)
        precondition(event?.getIntegerValueField(.mouseEventDeltaY) == -7)
        precondition(delta.event(at: .zero, leftDown: true, rightDown: false)?.type == .leftMouseDragged)
        precondition(delta.event(at: .zero, leftDown: false, rightDown: true)?.type == .rightMouseDragged)
        print("Mouse Look motion, safety gates and Quartz event tests passed.")
    }
}
