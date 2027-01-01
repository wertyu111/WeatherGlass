import Foundation

struct AIConfig {
    let baseURL: String
    let apiKey: String
    let model: String
}

struct ChatResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String?
        }
        let message: Message
    }
    let choices: [Choice]
}

enum AIError: LocalizedError {
    case badURL
    case empty
    case http(Int, String)

    var errorDescription: String? {
        switch self {
        case .badURL: return "接口地址不对"
        case .empty: return "AI 没说话"
        case .http(let code, let body): return "接口返回 \(code) \(body.prefix(120))"
        }
    }
}

final class AIClient {
    static let shared = AIClient()
    private init() {}

    func advice(for f: Forecast, place: String, config: AIConfig) async throws -> String {
        let base = config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/chat/completions") else { throw AIError.badURL }
        let body: [String: Any] = [
            "model": config.model,
            "temperature": 0.7,
            "messages": [
                ["role": "system", "content": "你是「琉璃天气」里的天气助理。用中文简短地给出行程、穿衣建议和提醒，语气轻松，80 字以内。"],
                ["role": "user", "content": describe(f, place: place)]
            ]
        ]
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw AIError.http(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let text = decoded.choices.first?.message.content, !text.isEmpty else { throw AIError.empty }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func describe(_ f: Forecast, place: String) -> String {
        let cur = f.current
        let kind = WeatherKind(code: cur.weather_code)
        var lines: [String] = []
        lines.append("地点：\(place)")
        lines.append("当前：\(kind.label)，\(Int(cur.temperature_2m.rounded()))°C，体感 \(Int(cur.apparent_temperature.rounded()))°C，湿度 \(Int(cur.relative_humidity_2m))%，风速 \(Int(cur.wind_speed_10m)) km/h，降水 \(cur.precipitation) mm")
        let days = f.daily
        for i in 0..<min(3, days.time.count) {
            let k = WeatherKind(code: days.weather_code[i])
            lines.append("\(days.time[i])：\(k.label)，\(Int(days.temperature_2m_min[i].rounded()))~\(Int(days.temperature_2m_max[i].rounded()))°C")
        }
        return lines.joined(separator: "\n")
    }
}
