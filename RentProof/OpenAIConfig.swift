import Foundation

enum OpenAIConfig {
    static var apiKey: String? {
        guard
            let key = Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String,
            !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !key.contains("YOUR_")
        else {
            return nil
        }
        return key
    }

    static var model: String {
        guard
            let model = Bundle.main.object(forInfoDictionaryKey: "OPENAI_MODEL") as? String,
            !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            return "gpt-5"
        }
        return model
    }
}
