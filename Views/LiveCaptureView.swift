import SwiftUI

struct LiveCaptureView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var liveCapture = LiveCaptureService.shared

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("iPhone Mirroring")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                if liveCapture.isCapturing {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 8, height: 8)
                        Text("LIVE")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Live View
            ZStack {
                Color.black.opacity(0.1)

                if let currentFrame = liveCapture.currentFrame {
                    Image(nsImage: currentFrame)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .transition(.opacity)
                } else {
                    // Placeholder
                    VStack(spacing: 16) {
                        Image(systemName: "iphone")
                            .font(.system(size: 80))
                            .foregroundColor(.gray.opacity(0.5))

                        Text("No iPhone Screen")
                            .font(.title3)
                            .foregroundColor(.secondary)

                        if !appState.isRunning {
                            Text("Press Start to begin")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Overlay indicators
                if appState.isProcessing {
                    VStack {
                        Spacer()

                        HStack {
                            Spacer()
                            ProgressView(appState.status)
                                .padding()
                                .background(Color.black.opacity(0.7))
                                .foregroundColor(.white)
                                .cornerRadius(8)
                            Spacer()
                        }

                        Spacer()
                    }
                }
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}
