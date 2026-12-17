import Cocoa

struct SnapZone {
    static func frame(for action: SnapAction, on screen: NSScreen) -> CGRect? {
        frame(for: action, in: screen.visibleFrame)
    }

    /// A screen taller than it is wide (e.g. rotated 90°).
    static func isPortrait(_ f: CGRect) -> Bool {
        f.height > f.width
    }

    static func frame(for action: SnapAction, in f: CGRect) -> CGRect? {
        if isPortrait(f), let row = portraitRowFrame(for: action, in: f) {
            return row
        }
        switch action {
        case .leftHalf:
            return CGRect(x: f.minX, y: f.minY, width: floor(f.width / 2), height: f.height)
        case .rightHalf:
            let halfW = floor(f.width / 2)
            return CGRect(x: f.minX + halfW, y: f.minY, width: f.width - halfW, height: f.height)
        case .topHalf:
            let halfH = floor(f.height / 2)
            return CGRect(x: f.minX, y: f.minY + halfH, width: f.width, height: f.height - halfH)
        case .bottomHalf:
            return CGRect(x: f.minX, y: f.minY, width: f.width, height: floor(f.height / 2))
        case .topLeft:
            let halfW = floor(f.width / 2)
            let halfH = floor(f.height / 2)
            return CGRect(x: f.minX, y: f.minY + halfH, width: halfW, height: f.height - halfH)
        case .topRight:
            let halfW = floor(f.width / 2)
            let halfH = floor(f.height / 2)
            return CGRect(x: f.minX + halfW, y: f.minY + halfH, width: f.width - halfW, height: f.height - halfH)
        case .bottomLeft:
            return CGRect(x: f.minX, y: f.minY, width: floor(f.width / 2), height: floor(f.height / 2))
        case .bottomRight:
            let halfW = floor(f.width / 2)
            return CGRect(x: f.minX + halfW, y: f.minY, width: f.width - halfW, height: floor(f.height / 2))
        case .leftThird:
            return CGRect(x: f.minX, y: f.minY, width: floor(f.width / 3), height: f.height)
        case .centerThird:
            let thirdW = floor(f.width / 3)
            return CGRect(x: f.minX + thirdW, y: f.minY, width: thirdW, height: f.height)
        case .rightThird:
            let thirdW = floor(f.width / 3)
            return CGRect(x: f.minX + thirdW * 2, y: f.minY, width: f.width - thirdW * 2, height: f.height)
        case .leftTwoThirds:
            let thirdW = floor(f.width / 3)
            return CGRect(x: f.minX, y: f.minY, width: thirdW * 2, height: f.height)
        case .centerTwoThirds:
            let sixthW = floor(f.width / 6)
            return CGRect(x: f.minX + sixthW, y: f.minY, width: f.width - sixthW * 2, height: f.height)
        case .rightTwoThirds:
            let thirdW = floor(f.width / 3)
            return CGRect(x: f.minX + thirdW, y: f.minY, width: f.width - thirdW, height: f.height)
        case .topLeftSixth, .topRightSixth:
            return splitRow(.leftThird, in: f, left: action == .topLeftSixth)
        case .middleLeftSixth, .middleRightSixth:
            return splitRow(.centerThird, in: f, left: action == .middleLeftSixth)
        case .bottomLeftSixth, .bottomRightSixth:
            return splitRow(.rightThird, in: f, left: action == .bottomLeftSixth)
        case .maximize:
            return f
        case .center:
            return nil
        case .restore, .nextDisplay, .previousDisplay:
            return nil
        }
    }

    private static func splitRow(_ third: SnapAction, in frame: CGRect, left: Bool) -> CGRect? {
        guard let row = portraitRowFrame(for: third, in: frame) else { return nil }
        let halves = row.divided(atDistance: floor(row.width / 2), from: .minXEdge)
        return left ? halves.slice : halves.remainder
    }

    /// On portrait screens thirds stack as rows: left → top, center → middle, right → bottom.
    private static func portraitRowFrame(for action: SnapAction, in f: CGRect) -> CGRect? {
        let thirdH = floor(f.height / 3)
        // Rounding remainder goes to the bottom row, like the right column in landscape.
        let bottomH = f.height - thirdH * 2
        switch action {
        case .leftThird:
            return CGRect(x: f.minX, y: f.maxY - thirdH, width: f.width, height: thirdH)
        case .centerThird:
            return CGRect(x: f.minX, y: f.minY + bottomH, width: f.width, height: thirdH)
        case .rightThird:
            return CGRect(x: f.minX, y: f.minY, width: f.width, height: bottomH)
        case .leftTwoThirds:
            return CGRect(x: f.minX, y: f.minY + bottomH, width: f.width, height: thirdH * 2)
        case .centerTwoThirds:
            let sixthH = floor(f.height / 6)
            return CGRect(x: f.minX, y: f.minY + sixthH, width: f.width, height: f.height - sixthH * 2)
        case .rightTwoThirds:
            return CGRect(x: f.minX, y: f.minY, width: f.width, height: f.height - thirdH)
        default:
            return nil
        }
    }
}
