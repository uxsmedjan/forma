import AppKit

/// AppKit uses a bottom-left origin. Accessibility uses the primary display's top-left.
enum Layout {
    static func flip(_ rect: CGRect, primaryTop: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryTop - rect.maxY, width: rect.width, height: rect.height)
    }

    static func screenIndex(_ frame: CGRect, displays: [CGRect]) -> Int? {
        func area(_ index: Int) -> CGFloat {
            let intersection = frame.intersection(displays[index])
            return intersection.isNull ? 0 : intersection.width * intersection.height
        }
        return displays.indices.max { area($0) < area($1) }
    }

    static func centered(_ frame: CGRect, in area: CGRect) -> CGRect {
        let w = min(frame.width, area.width), h = min(frame.height, area.height)
        return CGRect(x: floor(area.midX - w / 2), y: floor(area.midY - h / 2), width: w, height: h)
    }

    static func constrained(_ frame: CGRect, to area: CGRect) -> CGRect {
        let w = min(frame.width, area.width), h = min(frame.height, area.height)
        return CGRect(x: min(max(frame.minX, area.minX), area.maxX - w),
                      y: min(max(frame.minY, area.minY), area.maxY - h), width: w, height: h)
    }
}

final class WindowManager {
    static let shared = WindowManager()
    private var saved = [(window: AXUIElement, frame: CGRect)]()
    private let prefs = UserPreferences.shared
    private var primaryTop: CGFloat { NSScreen.screens.first?.frame.maxY ?? 0 }

    private func read(_ attribute: String, on element: AXUIElement) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &result) == .success else { return nil }
        return result
    }

    func focusedWindow() -> AXUIElement? {
        guard AXIsProcessTrusted(), let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != getpid(), !prefs.isAppIgnored(app.bundleIdentifier ?? "") else { return nil }
        let root = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(root, 0.15)
        guard let value = read(kAXFocusedWindowAttribute, on: root) ?? read(kAXMainWindowAttribute, on: root),
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        let window = value as! AXUIElement
        AXUIElementSetMessagingTimeout(window, 0.15)
        guard read("AXFullScreen", on: window) as? Bool != true else { return nil }
        return window
    }

    func frame(of window: AXUIElement) -> CGRect? {
        guard let position = read(kAXPositionAttribute, on: window), let dimensions = read(kAXSizeAttribute, on: window),
              CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(dimensions) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &point),
              AXValueGetValue(dimensions as! AXValue, .cgSize, &size) else { return nil }
        return Layout.flip(CGRect(origin: point, size: size), primaryTop: primaryTop)
    }

    func display(for frame: CGRect) -> NSScreen? {
        let screens = NSScreen.screens
        guard let i = Layout.screenIndex(frame, displays: screens.map(\.frame)) else { return nil }
        return screens[i]
    }

    private func write(_ frame: CGRect, to window: AXUIElement) {
        var target = Layout.flip(frame, primaryTop: primaryTop)
        guard let point = AXValueCreate(.cgPoint, &target.origin),
              let size = AXValueCreate(.cgSize, &target.size) else { return }
        // Some apps clamp the first move to the old display, or the first size to the old position.
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, size)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, point)
        AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, size)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, point)
    }

    func place(_ window: AXUIElement, in target: CGRect, original: CGRect) {
        if !saved.contains(where: { CFEqual($0.window, window) }) {
            if saved.count >= 100 { saved.removeFirst() }
            saved.append((window, original))
        }
        write(target, to: window)
    }

    private func takePrevious(_ window: AXUIElement) -> CGRect? {
        guard let i = saved.firstIndex(where: { CFEqual(window, $0.window) }) else { return nil }
        return saved.remove(at: i).frame
    }

    func detach(_ window: AXUIElement, at cursor: CGPoint) -> CGRect? {
        guard var original = takePrevious(window) else { return nil }
        original.origin = CGPoint(x: cursor.x - original.width / 2, y: cursor.y + 16 - original.height)
        write(original, to: window)
        return original
    }

    func apply(_ action: SnapAction?) {
        guard let window = focusedWindow(), let frame = frame(of: window), let screen = display(for: frame) else {
            NSSound.beep()
            return
        }
        guard let action else {
            let size = prefs.customWindowSize
            let target = CustomWindowSize.centeredFrame(size: CGSize(width: size.width, height: size.height), on: screen)
            place(window, in: target, original: frame)
            return
        }
        let ordered = NSScreen.screens.sorted {
            $0.frame.minX == $1.frame.minX ? $0.frame.minY > $1.frame.minY : $0.frame.minX < $1.frame.minX
        }
        func adjacent(_ direction: Int) -> NSScreen? {
            guard let i = ordered.firstIndex(of: screen), ordered.indices.contains(i + direction) else { return nil }
            return ordered[i + direction]
        }
        switch action {
        case .restore:
            guard let original = takePrevious(window) else { NSSound.beep(); return }
            if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(original) }) {
                write(original, to: window)
            } else { write(Layout.constrained(original, to: screen.visibleFrame), to: window) }
        case .center: place(window, in: Layout.centered(frame, in: screen.visibleFrame), original: frame)
        case .nextDisplay, .previousDisplay:
            guard let other = adjacent(action == .nextDisplay ? 1 : -1) else { NSSound.beep(); return }
            place(window, in: Layout.centered(frame, in: other.visibleFrame), original: frame)
        default:
            guard var target = SnapZone.frame(for: action, on: screen) else { return }
            let same = abs(frame.minX - target.minX) < 3 && abs(frame.minY - target.minY) < 3
                && abs(frame.width - target.width) < 3 && abs(frame.height - target.height) < 3
            if same, let move = action.neighbor, let other = adjacent(move.direction),
               let next = SnapZone.frame(for: move.opposite, on: other) { target = next }
            place(window, in: target, original: frame)
        }
    }
}

extension SnapAction {
    var neighbor: (direction: Int, opposite: SnapAction)? {
        switch self {
        case .leftHalf: return (-1, .rightHalf)
        case .rightHalf: return (1, .leftHalf)
        case .topLeft: return (-1, .topRight)
        case .topRight: return (1, .topLeft)
        case .bottomLeft: return (-1, .bottomRight)
        case .bottomRight: return (1, .bottomLeft)
        case .topLeftSixth: return (-1, .topRightSixth)
        case .topRightSixth: return (1, .topLeftSixth)
        case .middleLeftSixth: return (-1, .middleRightSixth)
        case .middleRightSixth: return (1, .middleLeftSixth)
        case .bottomLeftSixth: return (-1, .bottomRightSixth)
        case .bottomRightSixth: return (1, .bottomLeftSixth)
        case .leftThird: return (-1, .rightThird)
        case .rightThird: return (1, .leftThird)
        case .leftTwoThirds: return (-1, .rightTwoThirds)
        case .rightTwoThirds: return (1, .leftTwoThirds)
        default: return nil
        }
    }
}
