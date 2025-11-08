#!/bin/bash

echo "🧪 Hinge Copilot Test Suite"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Test 1: Check Ollama is running
echo "📊 Test 1: Ollama Service Status"
echo "─────────────────────────────────────"
if curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo "✅ Ollama is running"
    echo "   Models available:"
    curl -s http://localhost:11434/api/tags | python3 -c "import sys,json; [print(f\"   - {m['name']}\") for m in json.load(sys.stdin)['models']]"
else
    echo "❌ Ollama is not running"
    echo "   Start it with: ollama serve"
    exit 1
fi
echo ""

# Test 2: Test LLM Generation
echo "📊 Test 2: LLM Generation"
echo "─────────────────────────────────────"
echo "Testing with kimi-k2-thinking:cloud..."
RESPONSE=$(curl -s -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{
    "model": "kimi-k2-thinking:cloud",
    "prompt": "Say hello in exactly 3 words.",
    "stream": false,
    "options": {
      "num_predict": 50
    }
  }')

if echo "$RESPONSE" | grep -q '"done":true'; then
    echo "✅ LLM generation successful"
    REPLY=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('response') or d.get('thinking', '')[:100])")
    echo "   Generated: $REPLY"
else
    echo "❌ LLM generation failed"
    echo "$RESPONSE"
fi
echo ""

# Test 3: Check app is built
echo "📊 Test 3: Application Build"
echo "─────────────────────────────────────"
if [ -f "./.build/debug/HingeCopilot" ]; then
    echo "✅ App is built"
    ls -lh ./.build/debug/HingeCopilot
else
    echo "❌ App not built. Run: swift build"
    exit 1
fi
echo ""

# Test 4: Check if app is running
echo "📊 Test 4: Application Process"
echo "─────────────────────────────────────"
if pgrep -x "HingeCopilot" > /dev/null; then
    echo "✅ HingeCopilot is running"
    ps aux | grep HingeCopilot | grep -v grep | head -2
else
    echo "⚠️  HingeCopilot is not running"
    echo "   You can start it with: ./.build/debug/HingeCopilot"
fi
echo ""

# Test 5: Check permissions (will only work if app has tried to use them)
echo "📊 Test 5: System Permissions"
echo "─────────────────────────────────────"
echo "ℹ️  Permissions need to be checked from within the app"
echo "   The app will prompt you on first use"
echo ""

# Test 6: Test OCR capability (using a test image if available)
echo "📊 Test 6: OCR Test (Vision Framework)"
echo "─────────────────────────────────────"
echo "ℹ️  OCR will be tested when you run the full pipeline"
echo "   Vision framework is available on macOS by default"
echo ""

# Test 7: Environment variables
echo "📊 Test 7: Environment Configuration"
echo "─────────────────────────────────────"
echo "LOCAL_LLM_ENDPOINT: ${LOCAL_LLM_ENDPOINT:-http://localhost:11434 (default)}"
echo "LOCAL_LLM_MODEL: ${LOCAL_LLM_MODEL:-kimi-k2-thinking:cloud (default)}"
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Test Suite Complete!"
echo ""
echo "Next steps:"
echo "1. Make sure iPhone Mirroring is open with Hinge"
echo "2. Launch the app: ./.build/debug/HingeCopilot"
echo "3. Grant permissions when prompted"
echo "4. Go to Calibration tab and set coordinates"
echo "5. Press ⌥⌘H to test the full pipeline"
echo ""
