# Hinge Copilot - Architecture Documentation

## Overview

Hinge Copilot is a fully automated macOS application that uses computer vision, OCR, and local LLM to generate and send witty replies in dating app conversations.

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        User Interface                        │
│                         (SwiftUI)                           │
├─────────────────────────────────────────────────────────────┤
│  StatusView  │  SetupView  │  CalibrationView              │
└──────────────┴─────────────┴────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                       App State                              │
│                   (Observable Object)                        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      Core Services                           │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌──────────────────┐  ┌──────────────────┐               │
│  │ WindowCapture    │  │ ScrollService    │               │
│  │ Service          │  │                  │               │
│  │ (CoreGraphics)   │  │ (CGEvent)        │               │
│  └──────────────────┘  └──────────────────┘               │
│                                                              │
│  ┌──────────────────┐  ┌──────────────────┐               │
│  │ OCR Service      │  │ LocalLLM         │               │
│  │                  │  │ Service          │               │
│  │ (Vision)         │  │ (Ollama API)     │               │
│  └──────────────────┘  └──────────────────┘               │
│                                                              │
│  ┌──────────────────┐                                       │
│  │ InputAutomation  │                                       │
│  │ Service          │                                       │
│  │ (CGEvent)        │                                       │
│  └──────────────────┘                                       │
│                                                              │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                        Utilities                             │
├─────────────────────────────────────────────────────────────┤
│  HotkeyMonitor  │  PermissionsManager  │  Logger           │
└─────────────────────────────────────────────────────────────┘
```

## Pipeline Flow

### Phase 1: Trigger
```
User Press ⌥⌘H
    │
    ├─> HotkeyMonitor (Carbon Event Tap)
    │
    └─> ContentView.runHingeCopilotPipeline()
```

### Phase 2: Capture
```
WindowCaptureService
    │
    ├─> findIPhoneMirroringWindow()
    │   └─> CGWindowListCopyWindowInfo
    │
    ├─> getWindowBounds()
    │
    └─> captureWindow()
        └─> CGWindowListCreateImage
```

### Phase 3: Scroll & Multi-Capture
```
ScrollService
    │
    ├─> scrollToPosition(.top)
    │   ├─> CGEvent.scrollWheel (up × 20)
    │   └─> delay 300ms
    │
    ├─> captureWindow() → Image 1
    │
    ├─> scrollToPosition(.middle)
    │   ├─> scroll up × 20
    │   ├─> delay 500ms
    │   └─> scroll down × 10
    │
    ├─> captureWindow() → Image 2
    │
    ├─> scrollToPosition(.bottom)
    │   └─> scroll down × 20
    │
    └─> captureWindow() → Image 3
```

### Phase 4: OCR
```
OCRService
    │
    ├─> recognizeTextFromMultipleImages([Image1, Image2, Image3])
    │
    ├─> For each image:
    │   ├─> VNRecognizeTextRequest
    │   ├─> recognitionLevel = .accurate
    │   ├─> usesLanguageCorrection = true
    │   └─> Extract text
    │
    └─> removeDuplicateLines() → Full conversation text
```

### Phase 5: LLM Generation
```
LocalLLMService
    │
    ├─> checkHealth()
    │   └─> GET http://localhost:11434/api/tags
    │
    ├─> generateReply(conversationText)
    │   │
    │   ├─> Build prompt with system instructions
    │   ├─> POST http://localhost:11434/api/generate
    │   │   {
    │   │     "model": "kimi:k2-thinking",
    │   │     "prompt": "...",
    │   │     "stream": false,
    │   │     "options": {
    │   │       "temperature": 0.8,
    │   │       "top_p": 0.9,
    │   │       "num_predict": 100
    │   │     }
    │   │   }
    │   │
    │   └─> Extract reply text
    │
    └─> Return witty reply
```

### Phase 6: Automation
```
InputAutomationService
    │
    ├─> click(textFieldCoordinates)
    │   ├─> CGEvent.leftMouseDown
    │   ├─> delay 50ms
    │   └─> CGEvent.leftMouseUp
    │
    ├─> delay 500ms
    │
    ├─> copyToClipboard(reply)
    │   └─> NSPasteboard.general.setString()
    │
    ├─> delay 200ms
    │
    ├─> paste() // Cmd+V
    │   ├─> CGEvent.keyDown(V) + maskCommand
    │   └─> CGEvent.keyUp(V)
    │
    ├─> delay 500ms
    │
    └─> click(sendButtonCoordinates)
        └─> CGEvent click
```

## Key Technologies

### 1. Window Management (Core Graphics)
- **CGWindowListCopyWindowInfo**: List all windows
- **CGWindowListCreateImage**: Capture window screenshots
- Uses window IDs and bounds for precise capture

### 2. OCR (Vision Framework)
- **VNRecognizeTextRequest**: Apple's text recognition
- **Recognition Level**: `.accurate` for best quality
- **Language Correction**: Enabled for natural text
- Supports multiple candidates per recognition

### 3. Automation (Core Graphics Events)
- **CGEvent.scrollWheel**: Scroll automation
- **CGEvent.mouseEvent**: Click automation
- **CGEvent.keyboardEvent**: Keyboard input
- Posts to `.cghidEventTap` for system-wide events

### 4. Hotkey Monitoring (Carbon/Cocoa)
- **CGEvent.tapCreate**: Global event tap
- **Event Type**: `.keyDown`
- **Modifiers**: `.maskAlternate` + `.maskCommand`
- **Key Code**: 4 (H key)

### 5. Local LLM (Ollama API)
- **Endpoint**: `http://localhost:11434/api/generate`
- **Format**: JSON request/response
- **Streaming**: Supports both streaming and non-streaming
- **Models**: Any Ollama-compatible model

## Permissions Required

### Accessibility
**Purpose**: Hotkey monitoring, input automation
**API**: `AXIsProcessTrustedWithOptions`
**Usage**:
- Global hotkey detection
- Automated clicking
- Keyboard input injection

### Screen Recording
**Purpose**: Window capture
**API**: `CGWindowListCreateImage`
**Usage**:
- Screenshot capture from iPhone Mirroring window
- Triggered automatically on first capture attempt

### Input Monitoring
**Purpose**: Keyboard event monitoring
**API**: Bundled with Accessibility on modern macOS
**Usage**:
- Part of hotkey monitoring system

## Error Handling

### Window Capture Errors
```swift
enum WindowCaptureError: Error {
    case windowNotFound
    case captureFailedPermission
    case captureFailed
}
```

### OCR Errors
```swift
enum OCRError: Error {
    case noTextFound
    case visionFailed(Error)
    case invalidImage
}
```

### LLM Errors
```swift
enum LLMError: Error {
    case invalidURL
    case serviceUnavailable
    case invalidResponse
    case timeout
    case networkError(Error)
}
```

### Input Automation Errors
```swift
enum InputAutomationError: Error {
    case clickFailed
    case pasteFailed
    case invalidCoordinates
}
```

## State Management

### AppState (Observable Object)
- **Published Properties**:
  - `status: String` - Current pipeline status
  - `isProcessing: Bool` - Processing flag
  - `lastResponse: String` - Last generated reply
  - `logs: [LogEntry]` - Activity log
  - `llmConfig: LLMConfig` - LLM configuration
  - `textFieldCoordinates: CGPoint` - Calibrated position
  - `sendButtonCoordinates: CGPoint` - Calibrated position
  - `windowBounds: CGRect` - iPhone Mirroring window bounds

## Performance Considerations

### Timing Delays
- **Scroll delay**: 300ms between scrolls
- **Capture delay**: 500ms after scroll before capture
- **Click delay**: 50ms between mouse down/up
- **Paste delay**: 200ms before paste
- **LLM timeout**: 30 seconds

### Memory Management
- Uses `autoreleasepool` for scroll events
- Images are not retained after OCR
- Logs are limited to last 20 entries in UI

### Concurrency
- All async operations use `async/await`
- Main actor for UI updates
- Background processing for LLM calls

## Configuration

### Environment Variables
```bash
LOCAL_LLM_ENDPOINT="http://localhost:11434"
LOCAL_LLM_MODEL="kimi:k2-thinking"
```

### LLM Config Defaults
- **Endpoint**: `http://localhost:11434`
- **Model**: `kimi:k2-thinking`
- **Timeout**: 30 seconds
- **Temperature**: 0.8
- **Top P**: 0.9
- **Max Tokens**: 100

## Future Enhancements

### Potential Improvements
1. **Streaming LLM Responses**: Show reply generation in real-time
2. **Multiple App Support**: Detect and support other dating apps
3. **Custom Prompts**: User-configurable prompt templates
4. **Reply History**: Store and analyze past successful replies
5. **Smart Scrolling**: Detect scroll end automatically
6. **Image Analysis**: Use Vision to detect message bubbles
7. **Conversation Context**: Better context understanding
8. **A/B Testing**: Test different prompt styles

## Security & Privacy

### Data Flow
- All processing happens locally
- No external API calls (except localhost)
- No data storage or persistence
- Clipboard is cleared after use

### Permissions
- Minimal required permissions
- User must explicitly grant each permission
- App explains why each permission is needed

## Debugging

### Logging
All services use the centralized `Logger` utility:
```swift
Logger.shared.log("Message", emoji: "📝")
Logger.shared.section("Section Title")
Logger.shared.error("Error message")
```

### Log Format
```
📝 [14:32:45.123] [INFO] Message
```

### Debug Features
- Save captured images to temp directory
- Test calibration clicks
- LLM connection testing
- Real-time activity log in UI
