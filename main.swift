import Cocoa
import CoreGraphics
import ServiceManagement
import ApplicationServices

let kBackButton: Int64 = 3
let kForwardButton: Int64 = 4
let kVKLeftBracket: CGKeyCode = 33
let kVKRightBracket: CGKeyCode = 30

final class MouseRemapper {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var isRunning: Bool { eventTap != nil }

    func start() -> Bool {
        guard eventTap == nil else { return true }

        let mask: CGEventMask =
            (1 << CGEventType.otherMouseDown.rawValue) |
            (1 << CGEventType.otherMouseUp.rawValue)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon = refcon else {
                    return Unmanaged.passRetained(event)
                }
                let me = Unmanaged<MouseRemapper>.fromOpaque(refcon).takeUnretainedValue()
                return me.handle(type: type, event: event)
            },
            userInfo: selfPtr
        ) else {
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        guard let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        guard button == kBackButton || button == kForwardButton else {
            return Unmanaged.passRetained(event)
        }
        if type == .otherMouseDown {
            let keyCode = button == kBackButton ? kVKLeftBracket : kVKRightBracket
            sendCommandKey(keyCode)
        }
        return nil
    }

    private func sendCommandKey(_ keyCode: CGKeyCode) {
        let source = CGEventSource(stateID: .hidSystemState)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false) else {
            return
        }
        down.flags = .maskCommand
        up.flags = .maskCommand
        down.post(tap: .cgSessionEventTap)
        up.post(tap: .cgSessionEventTap)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let remapper = MouseRemapper()
    private let enabledItem = NSMenuItem(title: "Enabled", action: #selector(toggleEnabled), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLoginItem), keyEquivalent: "")

    private let defaults = UserDefaults.standard
    private let enabledKey = "enabled"

    func applicationDidFinishLaunching(_ notification: Notification) {
        if defaults.object(forKey: enabledKey) == nil {
            defaults.set(true, forKey: enabledKey)
        }

        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "arrow.left.arrow.right.circle", accessibilityDescription: "SideNav") {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "⇄"
            }
        }

        let menu = NSMenu()
        enabledItem.target = self
        loginItem.target = self
        menu.addItem(enabledItem)
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "☕ Buy Me a Coffee", action: #selector(openBuyMeACoffee), keyEquivalent: "").target = self
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Uninstall SideNav…", action: #selector(uninstall), keyEquivalent: "").target = self
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "Quit SideNav", action: #selector(quit), keyEquivalent: "q").target = self
        statusItem.menu = menu

        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off

        applyEnabledState(defaults.bool(forKey: enabledKey))
    }

    private func applyEnabledState(_ enabled: Bool) {
        if enabled {
            let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            let trusted = AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary)
            if !trusted || !remapper.start() {
                enabledItem.state = .off
                defaults.set(false, forKey: enabledKey)
                showAccessibilityAlert()
                return
            }
        } else {
            remapper.stop()
        }
        enabledItem.state = enabled ? .on : .off
    }

    @objc private func toggleEnabled() {
        let newValue = enabledItem.state != .on
        defaults.set(newValue, forKey: enabledKey)
        applyEnabledState(newValue)
    }

    @objc private func toggleLoginItem() {
        do {
            if loginItem.state == .on {
                try SMAppService.mainApp.unregister()
                loginItem.state = .off
            } else {
                try SMAppService.mainApp.register()
                loginItem.state = .on
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't update Login Item"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }

    @objc private func openBuyMeACoffee() {
        if let url = URL(string: "https://buymeacoffee.com/jackharvest") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func uninstall() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Uninstall SideNav?"
        alert.informativeText = "This turns off the remap, removes SideNav from Login Items, clears its saved settings, and moves SideNav.app to the Trash. You can restore it from the Trash if you change your mind."
        alert.addButton(withTitle: "Uninstall")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        remapper.stop()
        try? SMAppService.mainApp.unregister()

        if let bundleID = Bundle.main.bundleIdentifier {
            defaults.removePersistentDomain(forName: bundleID)
        }

        let bundleURL = Bundle.main.bundleURL
        try? FileManager.default.trashItem(at: bundleURL, resultingItemURL: nil)

        NSApplication.shared.terminate(nil)
    }

    private func showAccessibilityAlert() {
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Needed"
        alert.informativeText = "SideNav needs Accessibility access to remap your mouse's back/forward buttons. Enable it in System Settings > Privacy & Security > Accessibility, then toggle Enabled again."
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
