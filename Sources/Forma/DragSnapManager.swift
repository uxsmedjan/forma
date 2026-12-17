import AppKit

final class DragSnapManager {
    static let shared = DragSnapManager()
    private var monitor: Any?
    private var start: (window: AXUIElement, frame: CGRect, cursor: CGPoint)?
    private var moving = false
    private var destination: CGRect?
    private lazy var preview: NSPanel = {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        let view = NSView()
        view.wantsLayer = true
        view.layer?.cornerRadius = 13
        view.layer?.backgroundColor = NSColor.controlAccentColor.withAlphaComponent(0.19).cgColor
        view.layer?.borderWidth = 2
        view.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor
        panel.contentView = view
        return panel
    }()

    func setEnabled(_ enabled: Bool) {
        if enabled && monitor == nil {
            monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged, .leftMouseUp]) { [weak self] event in
                self?.handle(event)
            }
        } else if !enabled, let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
            reset()
        }
    }

    private func reset() {
        if destination != nil { preview.orderOut(nil) }
        start = nil
        destination = nil
        moving = false
    }

    private func handle(_ event: NSEvent) {
        let engine = WindowManager.shared
        if event.type == .leftMouseUp {
            defer { reset() }
            if let start, let destination, moving {
                engine.place(start.window, in: destination, original: start.frame)
            }
            return
        }
        let cursor = NSEvent.mouseLocation
        guard let start else {
            guard let window = engine.focusedWindow(), let frame = engine.frame(of: window),
                  cursor.y <= frame.maxY + 2, cursor.y >= frame.maxY - 55,
                  cursor.x >= frame.minX, cursor.x <= frame.maxX else { return }
            start = (window, frame, cursor)
            return
        }
        if !moving {
            let distance = hypot(cursor.x - start.cursor.x, cursor.y - start.cursor.y)
            guard distance >= 5, let frame = engine.frame(of: start.window),
                  hypot(frame.minX - start.frame.minX, frame.minY - start.frame.minY) > 3,
                  frame.size == start.frame.size else { return }
            moving = true
            if let restored = engine.detach(start.window, at: cursor) {
                self.start = (start.window, restored, start.cursor)
            }
        }
        let screen = Self.screen(at: cursor)
        let next = screen.flatMap { display in
            Self.snapZone(nsCursor: cursor, screenFrame: display.frame, edgeThreshold: 24, cornerRadius: 115,
                          shiftHeld: event.modifierFlags.contains(.shift), visibleFrame: display.visibleFrame)
                .flatMap { SnapZone.frame(for: $0, on: display) }
        }
        guard next != destination else { return }
        destination = next
        if let next {
            preview.setFrame(next.insetBy(dx: 4, dy: 4), display: true)
            preview.orderFrontRegardless()
        } else { preview.orderOut(nil) }
    }

    private static func screen(at point: CGPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
            ?? NSScreen.screens.first { $0.frame.insetBy(dx: -1, dy: -1).contains(point) }
    }

    func detectSnapZone(cursor: CGPoint) -> SnapAction? {
        guard let main = NSScreen.screens.first else { return nil }
        let point = CGPoint(x: cursor.x, y: main.frame.maxY - cursor.y)
        guard let screen = Self.screen(at: point) else { return nil }
        return Self.snapZone(nsCursor: point, screenFrame: screen.frame, edgeThreshold: 24, cornerRadius: 115)
    }

    /// Pure zone mapping in NS coordinates. On portrait screens the top and bottom
    /// edges snap to top/bottom halves instead of maximize/nothing.
    static func snapZone(nsCursor: CGPoint, screenFrame frame: CGRect,
                         edgeThreshold: CGFloat, cornerRadius: CGFloat,
                         shiftHeld: Bool = false, visibleFrame: CGRect? = nil) -> SnapAction? {
        let distLeft = nsCursor.x - frame.minX
        let distRight = frame.maxX - nsCursor.x
        let distTop = frame.maxY - nsCursor.y
        let distBottom = nsCursor.y - frame.minY

        let nearLeft = distLeft < edgeThreshold
        let nearRight = distRight < edgeThreshold
        let nearTop = distTop < edgeThreshold
        let nearBottom = distBottom < edgeThreshold

        let visible = visibleFrame ?? frame
        if shiftHeld, (nearLeft || nearRight), SnapZone.isPortrait(visible) {
            let fromTop = visible.maxY - nsCursor.y
            let rowHeight = floor(visible.height / 3)
            if fromTop < rowHeight { return nearLeft ? .topLeftSixth : .topRightSixth }
            if fromTop < 2 * rowHeight { return nearLeft ? .middleLeftSixth : .middleRightSixth }
            return nearLeft ? .bottomLeftSixth : .bottomRightSixth
        }

        let inCornerLeft = distLeft < cornerRadius
        let inCornerRight = distRight < cornerRadius
        let inCornerTop = distTop < cornerRadius
        let inCornerBottom = distBottom < cornerRadius

        // Corners first
        if nearTop && inCornerLeft { return .topLeft }
        if nearTop && inCornerRight { return .topRight }
        if nearLeft && inCornerTop { return .topLeft }
        if nearRight && inCornerTop { return .topRight }
        if nearLeft && inCornerBottom { return .bottomLeft }
        if nearRight && inCornerBottom { return .bottomRight }

        // Edges
        if nearLeft { return .leftHalf }
        if nearRight { return .rightHalf }
        if SnapZone.isPortrait(frame) {
            if nearBottom && inCornerLeft { return .bottomLeft }
            if nearBottom && inCornerRight { return .bottomRight }
            if nearTop { return .topHalf }
            if nearBottom { return .bottomHalf }
            return nil
        }
        if nearTop { return .maximize }

        return nil
    }

}
