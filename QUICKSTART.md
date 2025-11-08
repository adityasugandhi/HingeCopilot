# Quick Start Guide

Get Hinge Copilot running in 5 minutes!

## Prerequisites

- macOS 13.0+
- Xcode 15.0+
- Homebrew installed

## Step 1: Install Ollama (2 minutes)

```bash
# Install Ollama
brew install ollama

# Pull the Kimi K2 model (this takes a few minutes)
ollama pull kimi:k2-thinking

# Start Ollama server (keep this running)
ollama serve
```

**In a new terminal window, verify Ollama is running:**
```bash
curl http://localhost:11434/api/tags
```

You should see JSON output listing available models.

## Step 2: Build the App (1 minute)

### Option A: Using the build script
```bash
cd HingeCopilot
./build.sh
```

### Option B: Using Xcode
```bash
cd HingeCopilot
open HingeCopilot.xcodeproj  # or create an Xcode project
# Press Cmd+R to build and run
```

### Option C: Using Swift Package Manager
```bash
cd HingeCopilot
swift build -c release
./.build/release/HingeCopilot
```

## Step 3: Grant Permissions (1 minute)

When you first run the app, macOS will prompt you for permissions:

1. **Accessibility** - Click "Open System Preferences" and enable
2. **Screen Recording** - Click "Open System Preferences" and enable
3. **Input Monitoring** - Automatically granted with Accessibility

Or manually:
- Open **System Preferences** → **Privacy & Security**
- Add Hinge Copilot to:
  - Accessibility ✅
  - Screen Recording ✅
  - Input Monitoring ✅

## Step 4: Set Up iPhone Mirroring (30 seconds)

1. Open **iPhone Mirroring** on your Mac
2. Connect to your iPhone
3. Open **Hinge** and navigate to a conversation
4. Keep the window **visible** (don't minimize)

## Step 5: Calibrate (30 seconds)

In the Hinge Copilot app:

1. Go to **"Calibration"** tab
2. Click **"Capture Text Field"**
   - Move mouse to the text input in iPhone Mirroring
   - Wait 5 seconds
3. Click **"Capture Send Button"**
   - Move mouse to the send button
   - Wait 5 seconds

## Step 6: Use It! 🚀

Press **⌥⌘H** (Option + Command + H)

Watch the magic happen:
1. ✅ Captures conversation
2. ✅ Extracts text with OCR
3. ✅ Generates witty reply
4. ✅ Sends automatically

Check the **Status** tab to see real-time progress!

---

## Troubleshooting

### "Ollama service is not running"
```bash
# Start Ollama in a new terminal
ollama serve
```

### "Window not found"
- Make sure iPhone Mirroring is open and visible
- Try clicking on the iPhone Mirroring window first

### "Permission denied"
- Open System Preferences → Privacy & Security
- Grant all required permissions
- Restart the app

### Clicks are in wrong place
- Re-calibrate in the Calibration tab
- Make sure iPhone Mirroring window is in the same position

---

## Tips

- Keep Ollama running in the background
- Don't minimize iPhone Mirroring window
- First reply might take 5-10 seconds (local LLM warm-up)
- Subsequent replies are faster (2-5 seconds)

## Next Steps

- Read the full [README.md](README.md) for detailed info
- Check [ARCHITECTURE.md](ARCHITECTURE.md) for technical details
- Customize LLM settings with environment variables

---

**Happy dating! 💕**
