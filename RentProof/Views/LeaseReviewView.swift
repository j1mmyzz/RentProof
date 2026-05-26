import SwiftUI

struct LeaseReviewView: View {
    @EnvironmentObject private var appModel: AppModel

    @State private var isShowingPDFPicker = false
    @State private var pdfViewerItem: PDFViewerItem?
    @State private var isUploadingPDF = false
    @State private var isReviewingLease = false
    @State private var uploadMessage: String?
    @State private var reviewMessage: String?

    var body: some View {
        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RentProofCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeaderText(title: "Lease PDF")

                            HStack(spacing: 12) {
                                Image(systemName: appModel.rentProofCase.lease.hasPDF ? "doc.richtext.fill" : "doc.badge.plus")
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .foregroundStyle(Color.rentProofGreen)
                                    .background(Color.rentProofMint)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(appModel.rentProofCase.lease.pdfFileName ?? "No lease uploaded")
                                        .font(.headline)
                                        .foregroundStyle(Color.rentProofInk)
                                        .lineLimit(1)
                                    Text(appModel.rentProofCase.lease.remotePDFPath == nil ? "Choose a PDF from Files" : "PDF uploaded to your account")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Button {
                                isShowingPDFPicker = true
                            } label: {
                                Label(appModel.rentProofCase.lease.hasPDF ? "Replace PDF" : "Upload PDF", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(RentProofPrimaryButtonStyle())
                            .disabled(isUploadingPDF)

                            if isUploadingPDF {
                                ProgressView("Uploading lease...")
                                    .tint(Color.rentProofGreen)
                            }

                            if let uploadMessage {
                                Text(uploadMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }

                            if appModel.rentProofCase.lease.hasPDF {
                                Button {
                                    viewSavedPDF()
                                } label: {
                                    Label("View PDF", systemImage: "doc.text.magnifyingglass")
                                }
                                .buttonStyle(RentProofSecondaryButtonStyle())
                            }

                            Button {
                                Task {
                                    await reviewLeaseWithAI()
                                }
                            } label: {
                                Label("Review with AI", systemImage: "sparkles")
                            }
                            .buttonStyle(RentProofPrimaryButtonStyle())
                            .disabled(!appModel.rentProofCase.lease.hasPDF || isUploadingPDF || isReviewingLease)

                            if isReviewingLease {
                                ProgressView("Reviewing lease...")
                                    .tint(Color.rentProofGreen)
                            }

                            if let reviewMessage {
                                Text(reviewMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 12) {
                            if let score = appModel.rentProofCase.lease.aiSafetyScore {
                                leaseScoreView(score: score)
                            }

                            SectionHeaderText(title: "Review These Items")
                            ForEach(LeaseReviewItem.allCases) { item in
                                VStack(alignment: .leading, spacing: 8) {
                                    Toggle(item.rawValue, isOn: binding(for: item))
                                        .tint(Color.rentProofGreen)

                                    if let note = appModel.rentProofCase.lease.aiNotes[item.analysisKey], !note.isEmpty {
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: "text.magnifyingglass")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(Color.rentProofGreen)
                                                .frame(width: 20, height: 20)

                                            Text(note)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(Color.rentProofInk)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.rentProofMint)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                }
                            }
                        }
                    }

                    Text("RentProof helps flag things to review, but it is not legal advice.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                }
                .padding(20)
            }
        }
        .navigationTitle("Lease Review")
        .sheet(isPresented: $isShowingPDFPicker) {
            PDFDocumentPicker { url in
                Task {
                    await uploadPDF(from: url)
                }
            }
        }
        .sheet(item: $pdfViewerItem) { item in
            LeasePDFViewerSheet(url: item.url)
        }
    }

    private func uploadPDF(from url: URL) async {
        guard let userID = appModel.currentUser?.id else {
            uploadMessage = "Sign in before uploading a lease."
            return
        }

        isUploadingPDF = true
        uploadMessage = nil

        do {
            let upload = try await appModel.leasePDFStorageService.savePDF(from: url, userID: userID)
            appModel.rentProofCase.lease.pdfFileName = upload.fileName
            appModel.rentProofCase.lease.localPDFPath = upload.localURL.path()
            appModel.rentProofCase.lease.remotePDFURL = nil
            appModel.rentProofCase.lease.remotePDFPath = upload.remotePath
            appModel.rentProofCase.lease.uploadedAt = Date()
            try await appModel.save()
            uploadMessage = upload.remotePath == nil ? "PDF saved on this device." : "PDF uploaded and saved."
        } catch {
            uploadMessage = error.localizedDescription
        }

        isUploadingPDF = false
    }

    private func viewSavedPDF() {
        guard let localPDFPath = appModel.rentProofCase.lease.localPDFPath else {
            uploadMessage = "Replace the PDF once on this device before viewing it."
            return
        }

        let url = URL(filePath: localPDFPath)
        guard FileManager.default.fileExists(atPath: url.path()) else {
            uploadMessage = "RentProof could not find the saved PDF file."
            return
        }

        uploadMessage = nil
        pdfViewerItem = PDFViewerItem(url: url)
    }

    private func reviewLeaseWithAI() async {
        guard let path = appModel.rentProofCase.lease.localPDFPath else {
            reviewMessage = "Replace the PDF once on this device before using AI review."
            return
        }

        isReviewingLease = true
        reviewMessage = nil

        do {
            let review = try await appModel.leaseAIReviewService.reviewLeasePDF(at: path)
            appModel.rentProofCase.lease.reviewedItems = review.foundItems
            appModel.rentProofCase.lease.aiNotes = review.notesByItemKey
            appModel.rentProofCase.lease.aiSafetyScore = review.safetyScore
            appModel.rentProofCase.lease.aiRiskLevel = review.riskLevel
            appModel.rentProofCase.lease.aiSafetySummary = review.summary
            try await appModel.save()
            reviewMessage = "AI review finished. Check the marked items and notes."
        } catch {
            reviewMessage = error.localizedDescription
        }

        isReviewingLease = false
    }

    private func leaseScoreView(score: Int) -> some View {
        let clampedScore = min(max(score, 0), 100)
        let riskLevel = appModel.rentProofCase.lease.aiRiskLevel ?? "Unknown"
        let summary = appModel.rentProofCase.lease.aiSafetySummary ?? "AI review finished. Read the checklist details below."

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionHeaderText(title: "Lease Safety")
                    Text(riskLevel)
                        .font(.title3.bold())
                        .foregroundStyle(scoreColor(for: clampedScore))
                }

                Spacer()

                Text("\(clampedScore)")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundStyle(scoreColor(for: clampedScore))

                Text("/100")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.rentProofMint)
                    Capsule()
                        .fill(scoreColor(for: clampedScore))
                        .frame(width: proxy.size.width * CGFloat(clampedScore) / 100)
                }
            }
            .frame(height: 10)

            Text(summary)
                .font(.subheadline)
                .foregroundStyle(Color.rentProofInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(scoreColor(for: clampedScore).opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func scoreColor(for score: Int) -> Color {
        switch score {
        case 80...100:
            Color.rentProofGreen
        case 55..<80:
            Color.orange
        default:
            Color.red
        }
    }

    private func binding(for item: LeaseReviewItem) -> Binding<Bool> {
        Binding {
            appModel.rentProofCase.lease.reviewedItems.contains(item)
        } set: { isOn in
            if isOn {
                appModel.rentProofCase.lease.reviewedItems.insert(item)
            } else {
                appModel.rentProofCase.lease.reviewedItems.remove(item)
            }
            appModel.saveQuietly()
        }
    }
}

private struct PDFViewerItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct LeasePDFViewerSheet: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFViewer(url: url)
                .navigationTitle("Lease PDF")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Done") {
                        dismiss()
                    }
                }
        }
    }
}
