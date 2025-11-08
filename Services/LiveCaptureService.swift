import Foundation
import AppKit
import Combine

@MainActor
class LiveCaptureService: ObservableObject {
    static let shared = LiveCaptureService()

    @Published var currentFrame: NSImage?
    @Published var isCapturing: Bool = false

    private var captureTimer: Timer?
    private var windowID: CGWindowID?
    private let captureInterval: TimeInterval = 1.5 // Capture every 1.5 seconds

    private init() {}

    // MARK: - Start/Stop Live Capture

    func startCapture(windowID: CGWindowID) {
        self.windowID = windowID
        isCapturing = true

        Logger.shared.log("Starting live capture for window \(windowID)", emoji: "🎬")

        // Immediate first capture
        Task {
            await captureFrame()
        }

        // Setup periodic capture
        captureTimer = Timer.scheduledTimer(withTimeInterval: captureInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.captureFrame()
            }
        }
    }

    func stopCapture() {
        isCapturing = false
        captureTimer?.invalidate()
        captureTimer = nil

        Logger.shared.log("Stopped live capture", emoji: "⏸️")
    }

    // MARK: - Capture Frame

    private func captureFrame() async {
        guard let windowID = windowID else { return }

        do {
            let image = try await WindowCaptureService.shared.captureWindow(windowID: windowID)
            currentFrame = image
        } catch {
            Logger.shared.log("Live capture failed: \(error.localizedDescription)", emoji: "⚠️")
            // Don't stop on error, will retry next interval
        }
    }

    // MARK: - Manual Capture

    func captureNow() async -> NSImage? {
        guard let windowID = windowID else { return nil }

        do {
            let image = try await WindowCaptureService.shared.captureWindow(windowID: windowID)
            currentFrame = image
            return image
        } catch {
            Logger.shared.error("Manual capture failed: \(error.localizedDescription)")
            return nil
        }
    }
}
