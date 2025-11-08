#!/bin/bash

# Hinge Copilot Build Script

set -e

echo "🚀 Building Hinge Copilot..."

# Check if Xcode is installed
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Xcode is not installed. Please install Xcode from the App Store."
    exit 1
fi

# Check if Ollama is installed
if ! command -v ollama &> /dev/null; then
    echo "⚠️  Ollama is not installed. Install it with: brew install ollama"
    echo "    Then run: ollama pull kimi:k2-thinking"
fi

# Build the application using Swift Package Manager
echo "📦 Building with Swift Package Manager..."
swift build -c release

# Alternatively, build with Xcode
# echo "📦 Building with Xcode..."
# xcodebuild -scheme HingeCopilot -configuration Release build

echo "✅ Build complete!"
echo ""
echo "To run the application:"
echo "  1. Start Ollama: ollama serve"
echo "  2. Run the app: ./.build/release/HingeCopilot"
echo ""
echo "Or open in Xcode and run with Cmd+R"
