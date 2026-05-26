import Foundation
import PDFKit

struct LeaseAIReviewService {
    private let apiKey: String?
    private let model: String

    init(apiKey: String? = OpenAIConfig.apiKey, model: String = OpenAIConfig.model) {
        self.apiKey = apiKey
        self.model = model
    }

    func reviewLeasePDF(at path: String) async throws -> LeaseAIReview {
        guard let apiKey else {
            throw LeaseAIReviewError.missingAPIKey
        }

        let text = try extractText(from: path)
        guard !text.isEmpty else {
            throw LeaseAIReviewError.emptyPDFText
        }

        let requestBody = OpenAIResponsesRequest(
            model: model,
            instructions: """
            You review college apartment leases for a move-in checklist. This is not legal advice. Give the lease a safety score from 0 to 100, where 100 means tenant-friendly and low-risk, and 0 means highly risky or missing important protections. Set risk_level to Low, Medium, or High. The summary must clearly explain why the lease is safe or why it is unsafe, mentioning the most important protective or risky clauses. For each checklist item, decide whether the lease contains a relevant clause or amount/date/rule that the tenant should review. Mark found true only when the lease text provides evidence for that item. Extract the concrete value when available, such as "$700", "1st of each month", "$50 late fee", "tenant pays electric", or "30 days notice". Keep notes short and factual.
            """,
            input: """
            Review this lease text and answer the checklist.

            Checklist keys:
            - security_deposit
            - first_month_rent
            - rent_due_date
            - late_fees
            - utilities
            - repairs
            - cleaning_fees
            - move_out_notice
            - deposit_return

            Lease text:
            \(text)
            """,
            text: OpenAITextFormat(format: OpenAITextFormat.leaseReview)
        )

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/responses")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw LeaseAIReviewError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let apiError = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data)
            throw LeaseAIReviewError.openAI(apiError?.error.message ?? "OpenAI returned status \(httpResponse.statusCode).")
        }

        let openAIResponse = try JSONDecoder().decode(OpenAIResponsesResponse.self, from: data)
        guard let outputText = openAIResponse.outputText else {
            throw LeaseAIReviewError.invalidResponse
        }

        let review = try JSONDecoder().decode(LeaseAIReview.self, from: Data(outputText.utf8))
        return review
    }

    private func extractText(from path: String) throws -> String {
        let url = URL(filePath: path)
        guard let document = PDFDocument(url: url) else {
            throw LeaseAIReviewError.unreadablePDF
        }

        var text = ""
        for index in 0..<document.pageCount {
            if let pageText = document.page(at: index)?.string {
                text += pageText + "\n"
            }
        }

        return String(text.prefix(45_000)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct LeaseAIReview: Decodable {
    let safetyScore: Int
    let riskLevel: String
    let summary: String
    let items: [LeaseAIReviewItem]

    enum CodingKeys: String, CodingKey {
        case safetyScore = "safety_score"
        case riskLevel = "risk_level"
        case summary
        case items
    }

    var foundItems: Set<LeaseReviewItem> {
        Set(items.compactMap { result in
            guard result.found else { return nil }
            return LeaseReviewItem(analysisKey: result.key)
        })
    }

    var notesByItemKey: [String: String] {
        Dictionary(uniqueKeysWithValues: items.map { result in
            let value = result.value.trimmingCharacters(in: .whitespacesAndNewlines)
            let note = result.note.trimmingCharacters(in: .whitespacesAndNewlines)
            if value.isEmpty {
                return (result.key, note)
            } else if note.isEmpty {
                return (result.key, value)
            } else {
                return (result.key, "\(value): \(note)")
            }
        })
    }
}

struct LeaseAIReviewItem: Decodable {
    let key: String
    let found: Bool
    let value: String
    let note: String
}

enum LeaseAIReviewError: LocalizedError {
    case missingAPIKey
    case unreadablePDF
    case emptyPDFText
    case invalidResponse
    case openAI(String)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Add your OpenAI API key in Info.plist before reviewing a lease."
        case .unreadablePDF:
            "RentProof could not read that PDF."
        case .emptyPDFText:
            "RentProof could not find selectable text in that PDF. Try a text-based lease PDF instead of a scan."
        case .invalidResponse:
            "RentProof could not read the OpenAI review response."
        case .openAI(let message):
            message
        }
    }
}

private struct OpenAIResponsesRequest: Encodable {
    let model: String
    let instructions: String
    let input: String
    let text: OpenAITextFormat
}

private struct OpenAITextFormat: Encodable {
    let format: OpenAIResponseFormat

    static var leaseReview: OpenAIResponseFormat {
        OpenAIResponseFormat(
            type: "json_schema",
            name: "lease_review_checklist",
            strict: true,
            schema: [
                "type": "object",
                "additionalProperties": false,
                "properties": [
                    "safety_score": [
                        "type": "integer",
                        "minimum": 0,
                        "maximum": 100
                    ],
                    "risk_level": [
                        "type": "string",
                        "enum": ["Low", "Medium", "High"]
                    ],
                    "summary": [
                        "type": "string"
                    ],
                    "items": [
                        "type": "array",
                        "minItems": 9,
                        "maxItems": 9,
                        "items": [
                            "type": "object",
                            "additionalProperties": false,
                            "properties": [
                                "key": [
                                    "type": "string",
                                    "enum": LeaseReviewItem.allCases.map(\.analysisKey)
                                ],
                                "found": ["type": "boolean"],
                                "value": ["type": "string"],
                                "note": ["type": "string"]
                            ],
                            "required": ["key", "found", "value", "note"]
                        ]
                    ]
                ],
                "required": ["safety_score", "risk_level", "summary", "items"]
            ]
        )
    }
}

private struct OpenAIResponseFormat: Encodable {
    let type: String
    let name: String
    let strict: Bool
    let schema: [String: AnyEncodable]

    init(type: String, name: String, strict: Bool, schema: [String: Any]) {
        self.type = type
        self.name = name
        self.strict = strict
        self.schema = schema.mapValues(AnyEncodable.init)
    }
}

private struct OpenAIResponsesResponse: Decodable {
    let output: [OutputItem]?
    let outputTextValue: String?

    enum CodingKeys: String, CodingKey {
        case output
        case outputTextValue = "output_text"
    }

    var outputText: String? {
        if let outputTextValue {
            return outputTextValue
        }

        return output?
            .flatMap { $0.content ?? [] }
            .first(where: { $0.type == "output_text" })?
            .text
    }

    struct OutputItem: Decodable {
        let content: [ContentItem]?
    }

    struct ContentItem: Decodable {
        let type: String
        let text: String?
    }
}

private struct OpenAIErrorResponse: Decodable {
    let error: OpenAIAPIError

    struct OpenAIAPIError: Decodable {
        let message: String
    }
}

private struct AnyEncodable: Encodable {
    private let encodeValue: (Encoder) throws -> Void

    init(_ value: Any) {
        if let dictionary = value as? [String: Any] {
            self.encodeValue = { encoder in
                try dictionary.mapValues(AnyEncodable.init).encode(to: encoder)
            }
        } else if let array = value as? [Any] {
            self.encodeValue = { encoder in
                try array.map(AnyEncodable.init).encode(to: encoder)
            }
        } else if let string = value as? String {
            self.encodeValue = { encoder in
                var container = encoder.singleValueContainer()
                try container.encode(string)
            }
        } else if let bool = value as? Bool {
            self.encodeValue = { encoder in
                var container = encoder.singleValueContainer()
                try container.encode(bool)
            }
        } else if let int = value as? Int {
            self.encodeValue = { encoder in
                var container = encoder.singleValueContainer()
                try container.encode(int)
            }
        } else {
            self.encodeValue = { encoder in
                var container = encoder.singleValueContainer()
                try container.encodeNil()
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        try encodeValue(encoder)
    }
}
