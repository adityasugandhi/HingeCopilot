#!/usr/bin/env swift

import Foundation

// Test 1: Test Ollama Health Check
print("🔍 Testing Ollama Health Check...")

let healthURL = URL(string: "http://localhost:11434/api/tags")!
var request = URLRequest(url: healthURL)
request.httpMethod = "GET"
request.timeoutInterval = 5.0

let semaphore = DispatchSemaphore(value: 0)

let task = URLSession.shared.dataTask(with: request) { data, response, error in
    if let error = error {
        print("❌ Health check failed: \(error.localizedDescription)")
        semaphore.signal()
        return
    }

    guard let httpResponse = response as? HTTPURLResponse,
          httpResponse.statusCode == 200 else {
        print("❌ Health check failed: Invalid response")
        semaphore.signal()
        return
    }

    print("✅ Ollama is running and healthy!")
    semaphore.signal()
}

task.resume()
semaphore.wait()

// Test 2: Test LLM Generation
print("\n🤖 Testing LLM Generation...")

let generateURL = URL(string: "http://localhost:11434/api/generate")!
var generateRequest = URLRequest(url: generateURL)
generateRequest.httpMethod = "POST"
generateRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
generateRequest.timeoutInterval = 30.0

let requestBody: [String: Any] = [
    "model": "kimi-k2-thinking:cloud",
    "prompt": "Generate a short, witty, flirty response to: 'Hey! How's your day going?' Keep it 1-2 sentences.",
    "stream": false,
    "options": [
        "temperature": 0.8,
        "top_p": 0.9,
        "num_predict": 100
    ]
]

do {
    generateRequest.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
} catch {
    print("❌ Failed to encode request: \(error)")
    exit(1)
}

let generateTask = URLSession.shared.dataTask(with: generateRequest) { data, response, error in
    if let error = error {
        print("❌ Generation failed: \(error.localizedDescription)")
        semaphore.signal()
        return
    }

    guard let data = data else {
        print("❌ No data received")
        semaphore.signal()
        return
    }

    do {
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let reply = json["response"] as? String {
                print("✅ Generated reply (response field): \(reply)")
            } else if let thinking = json["thinking"] as? String {
                print("✅ Generated reply (thinking field): \(thinking)")
            } else {
                print("⚠️  Response structure:")
                print(String(data: data, encoding: .utf8) ?? "Unable to decode")
            }
        }
    } catch {
        print("❌ Failed to parse response: \(error)")
    }

    semaphore.signal()
}

generateTask.resume()
semaphore.wait()

print("\n✅ All tests completed!")
