import Carbon
import AppKit

typealias ShortcutKey = (modifiers: UInt32, keyCode: UInt32)

enum Command: Hashable {
    case snap(SnapAction)
    case custom

    static let all = SnapAction.allCases.map(Command.snap) + [.custom]

    var action: SnapAction? {
        if case .snap(let value) = self { return value }
        return nil
    }

    var shortcut: ShortcutKey? {
        if let action { return UserPreferences.shared.hotkey(for: action) }
        return UserPreferences.shared.customSizeHotkey
    }

    var override: ShortcutKey? {
        if let action { return UserPreferences.shared.customHotkey(for: action) }
        return UserPreferences.shared.customSizeHotkey
    }

    var description: String {
        guard let shortcut else { return tr("Assign", "Välj") }
        return KeyNames.shortcutString(modifiers: shortcut.modifiers, keyCode: shortcut.keyCode)
    }

    func assign(_ value: ShortcutKey?) {
        let prefs = UserPreferences.shared
        switch (action, value) {
        case let (.some(a), .some(s)): prefs.setCustomHotkey(for: a, modifiers: s.modifiers, keyCode: s.keyCode)
        case let (.some(a), nil): prefs.resetHotkey(for: a)
        case let (nil, .some(s)): prefs.setCustomSizeHotkey(modifiers: s.modifiers, keyCode: s.keyCode)
        case (nil, nil): prefs.clearCustomSizeHotkey()
        }
    }

    func title(portrait: Bool) -> String {
        guard let action else { return tr("Custom size", "Egen storlek") }
        switch action {
        case .leftHalf: return tr("Left half", "Vänster halva")
        case .rightHalf: return tr("Right half", "Höger halva")
        case .topHalf: return tr("Top half", "Övre halva")
        case .bottomHalf: return tr("Bottom half", "Nedre halva")
        case .topLeft: return tr("Top left", "Överst till vänster")
        case .topRight: return tr("Top right", "Överst till höger")
        case .bottomLeft: return tr("Bottom left", "Nederst till vänster")
        case .bottomRight: return tr("Bottom right", "Nederst till höger")
        case .leftThird: return portrait ? tr("Top third", "Övre tredjedelen") : tr("Left third", "Vänstra tredjedelen")
        case .rightThird: return portrait ? tr("Bottom third", "Nedre tredjedelen") : tr("Right third", "Högra tredjedelen")
        case .centerThird: return tr("Middle third", "Mellersta tredjedelen")
        case .leftTwoThirds: return portrait ? tr("Top two thirds", "Övre två tredjedelar") : tr("Left two thirds", "Vänstra två tredjedelar")
        case .rightTwoThirds: return portrait ? tr("Bottom two thirds", "Nedre två tredjedelar") : tr("Right two thirds", "Högra två tredjedelar")
        case .centerTwoThirds: return tr("Middle two thirds", "Mellersta två tredjedelar")
        case .topLeftSixth: return tr("Top left sixth", "Överst till vänster (1/6)")
        case .topRightSixth: return tr("Top right sixth", "Överst till höger (1/6)")
        case .middleLeftSixth: return tr("Middle left sixth", "Mitten till vänster (1/6)")
        case .middleRightSixth: return tr("Middle right sixth", "Mitten till höger (1/6)")
        case .bottomLeftSixth: return tr("Bottom left sixth", "Nederst till vänster (1/6)")
        case .bottomRightSixth: return tr("Bottom right sixth", "Nederst till höger (1/6)")
        case .center: return tr("Center", "Centrera")
        case .maximize: return tr("Maximize", "Maximera")
        case .restore: return tr("Restore", "Återställ")
        case .nextDisplay: return tr("Next display", "Nästa skärm")
        case .previousDisplay: return tr("Previous display", "Föregående skärm")
        }
    }

    func image(portrait: Bool) -> NSImage? {
        let symbol: String
        switch self {
        case .custom: symbol = "ruler"
        case .snap(.center): symbol = "scope"
        case .snap(.nextDisplay): symbol = "arrow.right.to.line"
        case .snap(.previousDisplay): symbol = "arrow.left.to.line"
        case .snap(.restore): symbol = "arrow.uturn.backward"
        case .snap(let action):
            let size = NSSize(width: 19, height: 19)
            let isRow = portrait && ["Thirds", "Two Thirds", "Sixths"].contains(action.category)
            let frame = isRow ? CGRect(x: 3, y: 1, width: 13, height: 17) : CGRect(x: 1, y: 3, width: 17, height: 13)
            guard let area = SnapZone.frame(for: action, in: frame) else { return nil }
            let image = NSImage(size: size, flipped: false) { _ in
                NSColor.black.set()
                NSBezierPath(roundedRect: frame, xRadius: 2, yRadius: 2).stroke()
                let inset: CGFloat = action.category == "Sixths" ? 0.8 : 1.4
                NSBezierPath(roundedRect: area.insetBy(dx: inset, dy: inset), xRadius: 1, yRadius: 1).fill()
                return true
            }
            image.isTemplate = true
            return image
        }
        return NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
    }
}

final class Shortcuts {
    static let shared = Shortcuts()
    private var references: [EventHotKeyRef] = []
    private(set) var unavailable = Set<Command>()
    private var handler: EventHandlerRef?

    func stop() {
        for ref in references { UnregisterEventHotKey(ref) }
        references.removeAll()
        unavailable.removeAll()
    }

    func start() {
        stop()
        if handler == nil {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var key = EventHotKeyID()
                let result = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                               EventParamType(typeEventHotKeyID), nil,
                                               MemoryLayout<EventHotKeyID>.size, nil, &key)
                guard result == noErr, key.signature == 0x52555446,
                      Command.all.indices.contains(Int(key.id)) else { return OSStatus(eventNotHandledErr) }
                let command = Command.all[Int(key.id)]
                WindowManager.shared.apply(command.action)
                return noErr
            }, 1, &spec, nil, &handler)
            if status != noErr { unavailable = Set(Command.all); return }
        }
        for (index, command) in Command.all.enumerated() {
            guard let pair = command.shortcut else { continue }
            let key = EventHotKeyID(signature: 0x52555446, id: UInt32(index))
            var ref: EventHotKeyRef?
            if RegisterEventHotKey(pair.keyCode, pair.modifiers, key, GetApplicationEventTarget(), 0, &ref) == noErr,
               let ref { references.append(ref) }
            else { unavailable.insert(command) }
        }
    }
}

func recordedKey(_ event: NSEvent) -> ShortcutKey? {
    let flags = event.modifierFlags
    guard !flags.intersection([.command, .control, .option]).isEmpty else { return nil }
    var mask: UInt32 = 0
    if flags.contains(.command) { mask |= UInt32(cmdKey) }
    if flags.contains(.option) { mask |= UInt32(optionKey) }
    if flags.contains(.control) { mask |= UInt32(controlKey) }
    if flags.contains(.shift) { mask |= UInt32(shiftKey) }
    return (mask, UInt32(event.keyCode))
}
