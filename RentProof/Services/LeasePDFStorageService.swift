import Foundation
import Supabase

struct LeasePDFStorageService {
    let client: SupabaseClient?
    private let bucketName = "leases"

    func savePDF(from sourceURL: URL, userID: String) async throws -> LeasePDFUpload {
        let didAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if didAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        let directory = try FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        .appending(path: "LeaseDocuments", directoryHint: .isDirectory)

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let fileName = sourceURL.lastPathComponent.isEmpty ? "Lease.pdf" : sourceURL.lastPathComponent
        let localURL = directory.appending(path: "\(userID)-lease.pdf")

        if FileManager.default.fileExists(atPath: localURL.path()) {
            try FileManager.default.removeItem(at: localURL)
        }

        try FileManager.default.copyItem(at: sourceURL, to: localURL)

        var remotePath: String?
        if let client {
            remotePath = try await uploadPDF(localURL, fileName: fileName, userID: userID, client: client)
        }

        return LeasePDFUpload(fileName: fileName, localURL: localURL, remotePath: remotePath)
    }

    private func uploadPDF(
        _ localURL: URL,
        fileName: String,
        userID: String,
        client: SupabaseClient
    ) async throws -> String {
        let data = try Data(contentsOf: localURL)
        let storageUserID = userID.lowercased()
        let safeFileName = fileName.replacingOccurrences(of: "/", with: "-")
        let path = "\(storageUserID)/leases/\(safeFileName)"

        try await client.storage
            .from(bucketName)
            .upload(
                path,
                data: data,
                options: FileOptions(
                    contentType: "application/pdf",
                    upsert: true
                )
            )

        return path
    }
}

struct LeasePDFUpload {
    let fileName: String
    let localURL: URL
    let remotePath: String?
}

enum LeasePDFStorageError: LocalizedError {
    var errorDescription: String? {
        "RentProof could not upload the lease PDF."
    }
}
