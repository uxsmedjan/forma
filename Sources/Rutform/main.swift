import AppKit
import SwiftUI

final class Rutform: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let model = PreferencesModel()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let prefs = UserPreferences.shared
    private var window: NSWindow?
    private var timer: Timer?
    private var ready: Bool { model.allowed && !model.conflict }

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.apply = { [weak self] in self?.syncEngines() }
        model.grant = {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        status.button?.image = menuMark("Rutform", fallback: "rectangle.split.2x1")
        status.button?.toolTip = "Rutform"
        status.menu = menu
        let events = NSWorkspace.shared.notificationCenter
        events.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        events.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.refresh() }
        timer?.tolerance = 0.6
        if !ready { settings() }
    }

    @objc private func refresh() {
        let trust = AXIsProcessTrusted()
        let conflict = !NSRunningApplication.runningApplications(withBundleIdentifier: "se.local.NudgeLocal").isEmpty
        guard model.allowed != trust || model.conflict != conflict else { return }
        model.allowed = trust
        model.conflict = conflict
        syncEngines()
    }

    private func syncEngines() {
        if ready && model.recording == nil { Shortcuts.shared.start() } else { Shortcuts.shared.stop() }
        DragSnapManager.shared.setEnabled(ready && prefs.dragSnapEnabled)
        model.unavailable = Shortcuts.shared.unavailable
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let engine = WindowManager.shared
        let window = ready ? engine.focusedWindow() : nil
        let screen = window.flatMap { engine.frame(of: $0) }.flatMap { engine.display(for: $0) }
        let portrait = screen.map { SnapZone.isPortrait($0.visibleFrame) } ?? false
        model.portrait = portrait
        let current = NSWorkspace.shared.frontmostApplication

        if model.conflict {
            menu.note(tr("Quit Nudge Local first", "Avsluta Nudge Local först"))
        } else if !model.allowed {
            menu.command(tr("Allow Accessibility…", "Tillåt Hjälpmedel…"), symbol: "hand.raised", model.grant)
        } else {
            if !model.unavailable.isEmpty {
                menu.command(tr("Review unavailable shortcuts…", "Granska upptagna kortkommandon…"),
                             symbol: "exclamationmark.triangle") { [weak self] in self?.settings() }
            }
            if let screen {
                menu.addItem(.sectionHeader(title: screen.localizedName))
            } else {
                menu.note(tr("No active window", "Inget aktivt fönster"))
            }
            func add(_ command: Command, to target: NSMenu) {
                var title = command.title(portrait: portrait)
                if command == .custom { title += " · \(Int(model.size.width)) × \(Int(model.size.height))" }
                let item = target.command(title) {
                    DispatchQueue.main.async { engine.apply(command.action) }
                }
                item.isEnabled = window != nil
                item.image = command.image(portrait: portrait)
                if command.shortcut != nil && !model.unavailable.contains(command) {
                    item.attributedTitle = NSAttributedString(string: title + "   " + command.description)
                }
            }
            func group(_ name: String, _ actions: [SnapAction]) {
                let sub = NSMenu(title: name)
                sub.autoenablesItems = false
                for action in actions { add(.snap(action), to: sub) }
                let parent = NSMenuItem(title: name, action: nil, keyEquivalent: "")
                parent.submenu = sub
                parent.isEnabled = window != nil
                menu.addItem(parent)
            }
            for action in [SnapAction.leftHalf, .rightHalf, .topHalf, .bottomHalf] { add(.snap(action), to: menu) }
            group(tr("Quarters", "Fjärdedelar"), [.topLeft, .topRight, .bottomLeft, .bottomRight])
            group(tr("Thirds", "Tredjedelar"), [.leftThird, .centerThird, .rightThird])
            group(tr("Sixths", "Sjättedelar"), [
                .topLeftSixth, .topRightSixth, .middleLeftSixth, .middleRightSixth, .bottomLeftSixth, .bottomRightSixth
            ])
            group(tr("Two thirds", "Två tredjedelar"), [.leftTwoThirds, .centerTwoThirds, .rightTwoThirds])
            menu.addItem(.separator())
            for action in [SnapAction.maximize, .center] { add(.snap(action), to: menu) }
            add(.custom, to: menu)
            add(.snap(.restore), to: menu)
            if NSScreen.screens.count > 1 {
                group(tr("Move to display", "Flytta till skärm"), [.previousDisplay, .nextDisplay])
            }
            if let current, current.processIdentifier != getpid(), let id = current.bundleIdentifier {
                let excluded = prefs.isAppIgnored(id)
                let appName = current.localizedName ?? id
                let label = excluded ? tr("Include ", "Inkludera ") : tr("Exclude ", "Undanta ")
                menu.addItem(.separator())
                menu.command(label + appName) { [weak self] in
                    guard let self else { return }
                    if excluded { prefs.removeIgnoredApp(id) } else { prefs.addIgnoredApp(id) }
                    model.ignored = prefs.ignoredApps
                }
            }
        }
        menu.addItem(.separator())
        menu.command(tr("Settings…", "Inställningar…"), symbol: "gearshape", key: ",") { [weak self] in self?.settings() }
        menu.addFooter("Rutform")
    }

    private func settings() {
        if window == nil {
            let panel = NSWindow(contentViewController: NSHostingController(rootView: PreferencesView(model: model)))
            panel.title = "Rutform"
            panel.styleMask = [.titled, .closable]
            panel.delegate = self
            panel.isReleasedWhenClosed = false
            panel.center()
            window = panel
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings()
        return true
    }

    func windowDidResignKey(_ notification: Notification) { model.stopRecording() }
    func windowWillClose(_ notification: Notification) { model.stopRecording() }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        Shortcuts.shared.stop()
        DragSnapManager.shared.setEnabled(false)
    }
}

let app = NSApplication.shared
let delegate = Rutform()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
