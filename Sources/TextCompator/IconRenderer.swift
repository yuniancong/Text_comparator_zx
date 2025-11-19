import AppKit

/// Renders menubar icons for Text_Compator based on capture state
enum IconRenderer {

    /// Create icon based on current capture state
    static func makeIcon(state: CaptureState) -> NSImage {
        let size = NSSize(width: 20, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()

        let color = NSColor.labelColor

        switch state {
        case .idle:
            drawIdleIcon(size: size, color: color)
        case .firstCaptured:
            drawFirstCapturedIcon(size: size, color: color)
        case .comparing:
            drawComparingIcon(size: size, color: color)
        case .completed:
            drawCompletedIcon(size: size, color: color)
        }

        image.unlockFocus()
        image.isTemplate = true
        return image
    }

    // MARK: - State Icons

    /// Idle state: Two empty rectangles
    private static func drawIdleIcon(size: NSSize, color: NSColor) {
        let width: CGFloat = 6
        let height: CGFloat = 10
        let spacing: CGFloat = 2
        let centerX = size.width / 2
        let centerY = size.height / 2

        // Left rectangle (empty)
        let leftRect = NSRect(
            x: centerX - width - spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let leftPath = NSBezierPath(roundedRect: leftRect, xRadius: 1.5, yRadius: 1.5)
        color.withAlphaComponent(0.4).setStroke()
        leftPath.lineWidth = 1.5
        leftPath.stroke()

        // Right rectangle (empty)
        let rightRect = NSRect(
            x: centerX + spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let rightPath = NSBezierPath(roundedRect: rightRect, xRadius: 1.5, yRadius: 1.5)
        color.withAlphaComponent(0.4).setStroke()
        rightPath.lineWidth = 1.5
        rightPath.stroke()
    }

    /// First captured: Left rectangle filled, right empty
    private static func drawFirstCapturedIcon(size: NSSize, color: NSColor) {
        let width: CGFloat = 6
        let height: CGFloat = 10
        let spacing: CGFloat = 2
        let centerX = size.width / 2
        let centerY = size.height / 2

        // Left rectangle (filled)
        let leftRect = NSRect(
            x: centerX - width - spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let leftPath = NSBezierPath(roundedRect: leftRect, xRadius: 1.5, yRadius: 1.5)
        color.setFill()
        leftPath.fill()

        // Right rectangle (empty)
        let rightRect = NSRect(
            x: centerX + spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let rightPath = NSBezierPath(roundedRect: rightRect, xRadius: 1.5, yRadius: 1.5)
        color.withAlphaComponent(0.4).setStroke()
        rightPath.lineWidth = 1.5
        rightPath.stroke()
    }

    /// Comparing: Both rectangles with arrows between them
    private static func drawComparingIcon(size: NSSize, color: NSColor) {
        let width: CGFloat = 6
        let height: CGFloat = 10
        let spacing: CGFloat = 4
        let centerX = size.width / 2
        let centerY = size.height / 2

        // Left rectangle
        let leftRect = NSRect(
            x: centerX - width - spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let leftPath = NSBezierPath(roundedRect: leftRect, xRadius: 1.5, yRadius: 1.5)
        color.setFill()
        leftPath.fill()

        // Right rectangle
        let rightRect = NSRect(
            x: centerX + spacing / 2,
            y: centerY - height / 2,
            width: width,
            height: height
        )
        let rightPath = NSBezierPath(roundedRect: rightRect, xRadius: 1.5, yRadius: 1.5)
        color.setFill()
        rightPath.fill()

        // Arrow between (⟺)
        let arrowY = centerY
        let arrowPath = NSBezierPath()
        // Horizontal line
        arrowPath.move(to: NSPoint(x: centerX - 1, y: arrowY))
        arrowPath.line(to: NSPoint(x: centerX + 1, y: arrowY))
        color.setStroke()
        arrowPath.lineWidth = 1
        arrowPath.stroke()
    }

    /// Completed: Checkmark
    private static func drawCompletedIcon(size: NSSize, color: NSColor) {
        let centerX = size.width / 2
        let centerY = size.height / 2
        let checkSize: CGFloat = 10

        // Draw checkmark
        let checkPath = NSBezierPath()
        checkPath.move(to: NSPoint(x: centerX - checkSize / 3, y: centerY))
        checkPath.line(to: NSPoint(x: centerX - checkSize / 6, y: centerY - checkSize / 3))
        checkPath.line(to: NSPoint(x: centerX + checkSize / 2.5, y: centerY + checkSize / 2.5))

        color.setStroke()
        checkPath.lineWidth = 2
        checkPath.lineCapStyle = .round
        checkPath.lineJoinStyle = .round
        checkPath.stroke()
    }
}
