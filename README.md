# Hinge Copilot

A fully automated macOS application that generates witty, charming replies for your Hinge conversations using a local LLM (Kimi K2-Thinking via Ollama).

## Features

- **Window Capture & OCR**: Captures screenshots from iPhone Mirroring and extracts chat text using Apple's Vision framework
- **Scroll Automation**: Automatically scrolls through conversations to capture full chat history
- **Local LLM Integration**: Uses Kimi K2-Thinking running locally via Ollama for generating replies
- **Input Automation**: Automatically clicks, pastes, and sends generated messages
- **Hotkey Trigger**: Press ⌥⌘H (Option + Command + H) to run the entire pipeline
- **SwiftUI Interface**: Clean, modern interface with status monitoring and calibration tools

## Architecture

```
HingeCopilot/
├── HingeCopilotApp.swift          # Main app entry point
├── ContentView.swift              # Main SwiftUI interface
├── Models/
│   ├── AppState.swift            # Observable app state
│   ├── ChatMessage.swift         # Chat data model
│   └── LLMConfig.swift           # LLM configuration
├── Services/
│   ├── WindowCaptureService.swift    # Screenshot capture
│   ├── OCRService.swift              # Vision OCR
│   ├── ScrollService.swift           # Scroll automation
│   ├── LocalLLMService.swift         # Ollama integration
│   └── InputAutomationService.swift  # Click/paste automation
├── Utilities/
│   ├── HotkeyMonitor.swift          # Global hotkey listener
│   ├── PermissionsManager.swift     # Permission management
│   └── Logger.swift                 # Logging utility
└── Views/
    ├── StatusView.swift             # Status display
    ├── SetupView.swift              # Setup instructions
    └── CalibrationView.swift        # Coordinate calibration
```

## Requirements

- macOS 13.0 or later
- Xcode 15.0 or later
- Ollama installed and running
- iPhone with Hinge app
- iPhone Mirroring capability

## Installation

### 1. Install Ollama and Model

```bash
# Install Ollama
brew install ollama

# Pull the Kimi K2-Thinking model
ollama pull kimi:k2-thinking

# Start Ollama server
ollama serve
```

Verify Ollama is running:
```bash
curl http://localhost:11434/api/tags
```

### 2. Build the Application

Open the project in Xcode:

```bash
cd HingeCopilot
open HingeCopilot.xcodeproj
```

Or build from command line:

```bash
xcodebuild -scheme HingeCopilot -configuration Release build
```

### 3. Grant Permissions

The app requires the following permissions:

- **Accessibility**: For hotkey monitoring and input automation
- **Screen Recording**: For capturing iPhone Mirroring window
- **Input Monitoring**: For keyboard automation

When you first run the app, macOS will prompt you for these permissions. You can also grant them manually:

1. Open **System Preferences** → **Privacy & Security**
2. Grant permissions for:
   - **Accessibility** → Add Hinge Copilot
   - **Screen Recording** → Add Hinge Copilot
   - **Input Monitoring** → Add Hinge Copilot

## Usage

### Quick Start

1. **Start Ollama**:
   ```bash
   ollama serve
   ```

2. **Launch Hinge Copilot**

3. **Start iPhone Mirroring**:
   - Open iPhone Mirroring on your Mac
   - Connect to your iPhone
   - Open Hinge and navigate to a conversation

4. **Calibrate Coordinates**:
   - Go to the "Calibration" tab
   - Click "Capture Text Field" and move mouse to the text input field
   - Click "Capture Send Button" and move mouse to the send button

5. **Use the App**:
   - Press **⌥⌘H** (Option + Command + H)
   - The app will:
     - Scroll through the conversation
     - Capture screenshots
     - Extract text with OCR
     - Generate a witty reply with the local LLM
     - Automatically send the message

### Pipeline Flow

```
User presses ⌥⌘H
    ↓
Find iPhone Mirroring window
    ↓
Scroll to top/middle/bottom positions
    ↓
Capture screenshots at each position
    ↓
Extract text with Vision OCR
    ↓
Send to local LLM (Kimi K2-Thinking)
    ↓
Receive generated reply
    ↓
Click text field → Paste → Click send
    ↓
Done! 🎉
```

## Configuration

### Environment Variables

You can customize the LLM configuration using environment variables:

```bash
export LOCAL_LLM_ENDPOINT="http://localhost:11434"
export LOCAL_LLM_MODEL="kimi:k2-thinking"
```

Then restart the app.

### Using Different Models

You can use any Ollama-compatible model:

```bash
# Pull a different model
ollama pull llama3.1:70b

# Set environment variable
export LOCAL_LLM_MODEL="llama3.1:70b"
```

## Troubleshooting

### LLM Connection Failed

**Issue**: "Ollama service is not running"

**Solution**:
```bash
# Check if Ollama is running
ps aux | grep ollama

# If not, start it
ollama serve

# Test connection
curl http://localhost:11434/api/tags
```

### Permissions Denied

**Issue**: "Accessibility permission required"

**Solution**:
1. Open **System Preferences** → **Privacy & Security**
2. Click the lock to make changes
3. Add Hinge Copilot to the relevant permission sections
4. Restart the app

### Window Not Found

**Issue**: "iPhone Mirroring window not found"

**Solution**:
- Make sure iPhone Mirroring is open and connected
- The window must be visible (not minimized)
- Try renaming if the window name doesn't match

### OCR Not Working

**Issue**: "No text found in image"

**Solution**:
- Ensure screen recording permission is granted
- Check that the conversation has visible text
- Try scrolling manually first to verify content is visible

### Calibration Issues

**Issue**: Clicks are not hitting the right spots

**Solution**:
- Re-calibrate coordinates in the Calibration tab
- Use "Test Calibration" buttons to verify positions
- Make sure iPhone Mirroring window is in the same position as during calibration

## Development

### Building from Source

```bash
# Clone the repository
git clone <your-repo-url>
cd HingeCopilot

# Open in Xcode
open HingeCopilot.xcodeproj

# Build and run
cmd + R
```

### Code Structure

- **Async/Await**: All operations use modern Swift concurrency
- **Modular Design**: Each service is independent and testable
- **Error Handling**: Comprehensive error handling with descriptive messages
- **Logging**: Timestamped console logs with emojis for easy debugging

### Extending the App

To add support for different dating apps:

1. Update `WindowCaptureService.findIPhoneMirroringWindow()` to detect the specific app
2. Adjust calibration coordinates for the new app's UI
3. Customize the LLM prompt in `LocalLLMService.generateReply()` if needed

## Safety & Privacy

- **Local Processing**: All LLM inference happens locally on your machine
- **No Data Collection**: No conversation data is sent to external servers
- **Privacy First**: Uses local OCR and local LLM for complete privacy
- **User Control**: You can review generated messages before they're sent (by disabling auto-send)

## License

MIT License - see LICENSE file for details

## Disclaimer

This app is for educational and entertainment purposes only. Use responsibly and always be genuine in your conversations. The best relationships are built on authentic communication!

## Credits

- Built with Swift and SwiftUI
- OCR powered by Apple's Vision framework
- LLM powered by Ollama and Kimi K2-Thinking
- Input automation using Core Graphics

---

**Made with ❤️ for better dating conversations**
