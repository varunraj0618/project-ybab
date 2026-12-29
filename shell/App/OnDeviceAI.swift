import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Answers the page's questions with Apple's on-device model: free, private, and offline.
enum OnDeviceAI {
    struct Failure: Error { let code: String }

    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// The page sends a conversation: its first turn holds the rules and a summary of the logs.
    static func answer(_ input: [[String: Any]], onText: @escaping (String) -> Void) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard available else { throw Failure(code: "unavailable") }
            var turns = input.compactMap { t -> (String, String)? in
                guard let r = t["role"] as? String, let c = t["content"] as? String else { return nil }
                return (r, c)
            }
            guard !turns.isEmpty else { throw Failure(code: "invalid_argument") }
            // The small model has a short context, so the rules and summary are trimmed from the end and older turns dropped.
            var instructions = ""
            if turns.count > 1, turns[0].0 == "user" { instructions = String(turns.removeFirst().1.prefix(6000)); if turns.first?.0 == "assistant" { turns.removeFirst() } }
            let question = turns.popLast()?.1 ?? ""
            var history = ""
            for (r, c) in turns.suffix(6) { history += (r == "user" ? "Parent: " : "You: ") + c.prefix(600) + "\n" }
            let prompt = (history.isEmpty ? "" : "Earlier in this chat:\n" + history + "\n") + String(question.suffix(2500))
            let session = instructions.isEmpty ? LanguageModelSession() : LanguageModelSession(instructions: instructions)
            var text = ""
            do {
                for try await partial in session.streamResponse(to: prompt) {
                    try Task.checkCancellation()
                    text = partial.content
                    onText(text)
                }
            } catch let e as LanguageModelSession.GenerationError {
                switch e {
                case .exceededContextWindowSize: throw Failure(code: "too_long")
                case .guardrailViolation: throw Failure(code: "refused")
                default: throw Failure(code: "unavailable")
                }
            }
            return text
        }
        #endif
        throw Failure(code: "unavailable")
    }
}
