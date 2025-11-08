#!/bin/bash

echo "Testing Ollama API with kimi-k2-thinking:cloud model..."
echo ""

curl -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{
    "model": "kimi-k2-thinking:cloud",
    "prompt": "Generate a short, witty, flirty response to this message: \"Hey! How was your weekend?\" Keep it 1-2 sentences, be charming and playful.",
    "stream": false,
    "options": {
      "temperature": 0.8,
      "top_p": 0.9,
      "num_predict": 100
    }
  }' | python3 -m json.tool

echo ""
echo "Test complete!"
