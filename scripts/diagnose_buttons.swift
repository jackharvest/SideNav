// Logs mouse button numbers as you click them, to confirm which numbers your
// mouse's back/forward buttons report. Useful if SideNav's remap doesn't work
// for your specific mouse - the back/forward buttons might not be 3 and 4.
//
// Usage:
//   swiftc diagnose_buttons.swift -o diagnose_buttons
//   ./diagnose_buttons
// (Grant Accessibility permission to your terminal app if prompted.)

import Cocoa
import CoreGraphics

print("Click your mouse buttons to see their numbers. Ctrl-C to quit.")

let eventMask: CGEventMask =
    (1 << CGEventType.otherMouseDown.rawValue) |
    (1 << CGEventType.leftMouseDown.rawValue) |
    (1 << CGEventType.rightMouseDown.rawValue)

func callback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    let buttonNumber = event.getIntegerValueField(.mouseEventButtonNumber)
    print("buttonNumber: \(buttonNumber)")
    return Unmanaged.passRetained(event)
}

guard let tap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: eventMask,
    callback: callback,
    userInfo: nil
) else {
    print("Failed to create event tap. Grant Accessibility permission to this terminal app in System Settings > Privacy & Security > Accessibility, then retry.")
    exit(1)
}

let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
CFRunLoopRun()
