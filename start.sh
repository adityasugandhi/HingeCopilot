#!/bin/bash

# Hinge Copilot Quick Start Script

set -e

echo "🎯 Starting Hinge Copilot..."
echo ""

# Check if Ollama is running
if ! curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo "⚠️  Ollama is not running!"
    echo "    Starting Ollama in the background..."
    ollama serve &
    OLLAMA_PID=$!
    echo "    Waiting for Ollama to start..."
    sleep 3
else
    echo "✅ Ollama is already running"
fi

# Check if the model is available
echo "🔍 Checking for Kimi K2-Thinking model..."
if ! ollama list | grep -q "kimi:k2-thinking"; then
    echo "⚠️  Kimi K2-Thinking model not found!"
    echo "    Pulling model (this may take a while)..."
    ollama pull kimi:k2-thinking
fi

echo "✅ Model is available"
echo ""

# Set environment variables
export LOCAL_LLM_ENDPOINT="http://localhost:11434"
export LOCAL_LLM_MODEL="kimi:k2-thinking"

echo "🚀 Launching Hinge Copilot..."
echo "   LLM Endpoint: $LOCAL_LLM_ENDPOINT"
echo "   LLM Model: $LOCAL_LLM_MODEL"
echo ""

# Check if the app is built
if [ -f "./.build/release/HingeCopilot" ]; then
    ./.build/release/HingeCopilot
elif [ -f "./HingeCopilot.app" ]; then
    open ./HingeCopilot.app
else
    echo "❌ App not found. Please build first:"
    echo "    ./build.sh"
    echo "    or open the project in Xcode"
    exit 1
fi

# Cleanup: kill Ollama if we started it
if [ ! -z "$OLLAMA_PID" ]; then
    trap "kill $OLLAMA_PID 2>/dev/null" EXIT
fi
