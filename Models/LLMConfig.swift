import Foundation

struct LLMConfig {
    var endpoint: String
    var model: String
    var timeout: TimeInterval

    init() {
        // Read from environment variables or use defaults
        self.endpoint = ProcessInfo.processInfo.environment["LOCAL_LLM_ENDPOINT"] ?? "http://localhost:11434"
        self.model = ProcessInfo.processInfo.environment["LOCAL_LLM_MODEL"] ?? "kimi-k2-thinking:cloud"
        self.timeout = 30.0 // 30 seconds timeout for local inference
    }

    var apiURL: URL? {
        URL(string: "\(endpoint)/api/generate")
    }

    var healthCheckURL: URL? {
        URL(string: "\(endpoint)/api/tags")
    }
}

struct OllamaRequest: Codable {
    let model: String
    let prompt: String
    let stream: Bool
    let options: OllamaOptions?

    struct OllamaOptions: Codable {
        let temperature: Double
        let top_p: Double
        let max_tokens: Int?

        enum CodingKeys: String, CodingKey {
            case temperature
            case top_p
            case max_tokens = "num_predict"
        }
    }
}

struct OllamaResponse: Codable {
    let model: String
    let response: String?
    let thinking: String?
    let done: Bool
    let context: [Int]?

    enum CodingKeys: String, CodingKey {
        case model
        case response
        case thinking
        case done
        case context
    }

    var actualResponse: String {
        // Some models (like DeepSeek R1/Kimi) use "thinking", others use "response"
        return response ?? thinking ?? ""
    }
}
