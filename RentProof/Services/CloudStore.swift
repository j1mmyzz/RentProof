import Foundation
import Supabase

@MainActor
protocol CloudStoring {
    func loadCase(for userID: String) async throws -> RentProofCase?
    func save(_ rentProofCase: RentProofCase, for userID: String) async throws
}

struct LocalJSONCloudStore: CloudStoring {
    func loadCase(for userID: String) async throws -> RentProofCase? {
        let url = try fileURL(for: userID)
        guard FileManager.default.fileExists(atPath: url.path()) else { return nil }
        let data = try Data(contentsOf: url)
        return try JSONDecoder.rentProof.decode(RentProofCase.self, from: data)
    }

    func save(_ rentProofCase: RentProofCase, for userID: String) async throws {
        let url = try fileURL(for: userID)
        let data = try JSONEncoder.rentProof.encode(rentProofCase)
        try data.write(to: url, options: .atomic)
    }

    private func fileURL(for userID: String) throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return directory.appending(path: "rentproof-\(userID).json")
    }
}

struct SupabaseCloudStore: CloudStoring {
    let client: SupabaseClient

    func loadCase(for userID: String) async throws -> RentProofCase? {
        let rows: [RentProofCaseRow] = try await client
            .from("rentproof_cases")
            .select()
            .eq("user_id", value: userID)
            .limit(1)
            .execute()
            .value

        return rows.first?.caseData
    }

    func save(_ rentProofCase: RentProofCase, for userID: String) async throws {
        try await client
            .from("rentproof_cases")
            .upsert(RentProofCaseUpsert(userID: userID, caseData: rentProofCase))
            .execute()
    }
}

private struct RentProofCaseRow: Decodable {
    let userID: String
    let caseData: RentProofCase

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case caseData = "case_data"
    }
}

private struct RentProofCaseUpsert: Encodable {
    let userID: String
    let caseData: RentProofCase

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case caseData = "case_data"
    }
}

enum CloudStoreError: LocalizedError {
    case encodingFailed

    var errorDescription: String? {
        "RentProof could not prepare your move-in data for cloud sync."
    }
}

private extension JSONEncoder {
    static var rentProof: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var rentProof: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
