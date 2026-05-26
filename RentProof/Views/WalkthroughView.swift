import SwiftUI

struct WalkthroughView: View {
    @EnvironmentObject private var appModel: AppModel

    @State private var isAddingArea = false
    @State private var customAreaName = ""

    var body: some View {
        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Room Walkthrough")
                            .font(.title.bold())
                            .foregroundStyle(Color.rentProofInk)
                        Text("Add each area, record a video, then mark the condition before move-in.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                if appModel.rentProofCase.areas.isEmpty {
                        RentProofCard {
                            VStack(spacing: 12) {
                                Image(systemName: "video.badge.plus")
                                    .font(.largeTitle)
                                    .foregroundStyle(Color.rentProofGreen)
                                Text("No areas yet")
                                    .font(.headline)
                                Text("Add each room or area before recording your move-in walkthrough.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                }

                    ForEach($appModel.rentProofCase.areas) { $area in
                        NavigationLink {
                            AreaDetailView(area: $area)
                        } label: {
                            RentProofCard {
                                HStack(spacing: 14) {
                                    Image(systemName: area.isComplete ? "video.fill" : "video")
                                        .font(.headline)
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(area.isComplete ? Color.rentProofGreen : .secondary)
                                        .background(area.isComplete ? Color.rentProofMint : Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(area.name)
                                            .font(.headline)
                                            .foregroundStyle(Color.rentProofInk)
                                        HStack {
                                            StatusPill(status: area.status)
                                            Text(area.isComplete ? "Video saved" : "Needs video")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Walkthrough")
        .toolbar {
            Button("Add Area") {
                isAddingArea = true
            }
        }
        .confirmationDialog("Add Area", isPresented: $isAddingArea) {
            ForEach(AreaPreset.allCases) { preset in
                Button(preset.rawValue) {
                    appModel.rentProofCase.areas.append(WalkthroughArea(name: preset.rawValue))
                    appModel.saveQuietly()
                }
            }
        }
    }
}
