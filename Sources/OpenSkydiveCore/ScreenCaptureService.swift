import CoreImage
import CoreVideo
import Foundation
import ImageIO
import ScreenCaptureKit

enum ScreenCaptureError: Error {
    case noDisplay
}

final class ScreenCaptureService: NSObject, SCStreamOutput {
    private var stream: SCStream?
    private let queue = DispatchQueue(label: "com.openskydive.capture")
    private let lock = NSLock()
    private var latestFrame: Data?
    private var frameSemaphore = DispatchSemaphore(value: 0)

    private(set) var isCapturing = false
    private(set) var capturedPixelSize = CGSize.zero

    var targetWidth: CGFloat
    var fps: Int
    let jpegQuality: CGFloat

    var onFrame: ((Data) -> Void)?

    init(targetWidth: CGFloat = 1280, fps: Int = 4, jpegQuality: CGFloat = 0.6) {
        self.targetWidth = targetWidth
        self.fps = max(1, fps)
        self.jpegQuality = jpegQuality
        super.init()
    }

    var currentFrame: Data? {
        lock.lock()
        defer { lock.unlock() }
        return latestFrame
    }

    private func setCapturedSize(_ size: CGSize) {
        lock.lock()
        defer { lock.unlock() }
        capturedPixelSize = size
    }

    func start() {
        guard !isCapturing else { return }
        isCapturing = true
        lock.lock()
        latestFrame = nil
        lock.unlock()
        Task { [weak self] in
            do {
                try await self?.beginCapture()
            } catch {
                self?.isCapturing = false
            }
        }
    }

    func stop() {
        isCapturing = false
        let stream = self.stream
        self.stream = nil
        Task {
            try? await stream?.stopCapture()
        }
    }

    func waitForFrame(timeout: DispatchTime = .now() + 2) -> Data? {
        _ = frameSemaphore.wait(timeout: timeout)
        return currentFrame
    }

    private func beginCapture() async throws {
        let content = try await SCShareableContent.current
        guard let display = content.displays.first else {
            throw ScreenCaptureError.noDisplay
        }

        let config = SCStreamConfiguration()
        config.width = Int(display.width)
        config.height = Int(display.height)
        config.minimumFrameInterval = CMTime(value: 1, timescale: Int32(fps))
        config.queueDepth = 5
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.showsCursor = true
        config.capturesAudio = false

        let nativeWidth = CGFloat(config.width)
        let nativeHeight = CGFloat(config.height)
        let scaledHeight = nativeWidth > 0 ? round(targetWidth * nativeHeight / nativeWidth) : 0
        setCapturedSize(CGSize(width: targetWidth, height: scaledHeight))

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let stream = SCStream(filter: filter, configuration: config, delegate: nil)
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
        self.stream = stream
        try await stream.startCapture()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of outputType: SCStreamOutputType) {
        guard outputType == .screen else { return }
        guard let data = Self.jpegData(from: sampleBuffer, targetWidth: targetWidth, quality: jpegQuality) else { return }
        lock.lock()
        latestFrame = data
        lock.unlock()
        frameSemaphore.signal()
        onFrame?(data)
    }

    static func jpegData(from sampleBuffer: CMSampleBuffer, targetWidth: CGFloat, quality: CGFloat) -> Data? {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))
        guard width > 0, height > 0 else { return nil }
        let scale = min(1, targetWidth / width)
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let scaled = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, "public.jpeg" as CFString, 1, nil) else {
            return nil
        }
        let properties = [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
        CGImageDestinationAddImage(destination, cgImage, properties)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }
}
