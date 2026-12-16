import CoreGraphics
import Foundation

public struct CoordinateScaler {
    public let captureSize: CGSize
    public let screenFrame: CGRect

    public init(captureSize: CGSize, screenFrame: CGRect) {
        self.captureSize = captureSize
        self.screenFrame = screenFrame
    }

    public func toScreenPoint(x: Double, y: Double) -> CGPoint {
        let sx = captureSize.width > 0 ? CGFloat(x) / captureSize.width : 0
        let sy = captureSize.height > 0 ? CGFloat(y) / captureSize.height : 0
        let screenX = screenFrame.minX + sx * screenFrame.width
        let screenY = screenFrame.maxY - sy * screenFrame.height
        return CGPoint(x: screenX, y: screenY)
    }

    public func toScreenRect(x: Double, y: Double, width: Double, height: Double) -> CGRect {
        let topLeft = toScreenPoint(x: x, y: y)
        let bottomRight = toScreenPoint(x: x + width, y: y + height)
        return CGRect(
            x: topLeft.x,
            y: bottomRight.y,
            width: bottomRight.x - topLeft.x,
            height: topLeft.y - bottomRight.y
        )
    }
}
