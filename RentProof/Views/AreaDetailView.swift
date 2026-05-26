import AVKit
import SwiftUI
import UniformTypeIdentifiers

struct AreaDetailView: View {
    @EnvironmentObject private var appModel: AppModel
    @Binding var area: WalkthroughArea

    @State private var isShowingCamera = false
    @State private var videoPlayerItem: VideoPlayerItem?
    @State private var videoSourceType: UIImagePickerController.SourceType?
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.rentProofBackground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    RentProofCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeaderText(title: "Area")
                            TextField("Area name", text: $area.name)
                                .textFieldStyle(.roundedBorder)

                            Picker("Condition", selection: $area.status) {
                                ForEach(AreaStatus.allCases) { status in
                                    Text(status.rawValue).tag(status)
                                }
                            }
                            .pickerStyle(.segmented)

                            StatusPill(status: area.status)
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeaderText(title: "Video Evidence")
                            Button {
                                startVideoCapture()
                            } label: {
                                Label(area.isComplete ? "Record Again" : "Record Video", systemImage: "video.fill")
                            }
                            .buttonStyle(RentProofPrimaryButtonStyle())

                            if area.isComplete {
                                Label("Video saved", systemImage: "checkmark.circle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.rentProofGreen)

                                Button {
                                    playSavedVideo()
                                } label: {
                                    Label("Watch Video", systemImage: "play.circle.fill")
                                }
                                .buttonStyle(RentProofSecondaryButtonStyle())
                            }
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeaderText(title: "Notes")
                            TextEditor(text: $area.notes)
                                .frame(minHeight: 130)
                                .padding(8)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }

                    RentProofCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                SectionHeaderText(title: "Capture Checklist")
                                Spacer()
                                Text("\(completedCaptureCount)/\(captureChecklist.count)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color.rentProofGreen)
                            }

                            ForEach(captureChecklist, id: \.self) { item in
                                Button {
                                    toggleCaptureItem(item)
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: area.completedCaptureItems.contains(item) ? "checkmark.circle.fill" : "circle")
                                            .font(.headline)
                                            .foregroundStyle(area.completedCaptureItems.contains(item) ? Color.rentProofGreen : .secondary)

                                        Text(item)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Color.rentProofInk)

                                        Spacer()
                                    }
                                    .padding(.vertical, 6)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .padding(.horizontal, 4)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle(area.name)
        .onChange(of: area) {
            appModel.saveQuietly()
        }
        .sheet(isPresented: $isShowingCamera, onDismiss: {
            videoSourceType = nil
        }) {
            CameraVideoPicker(sourceType: videoSourceType ?? .photoLibrary) { sourceURL in
                do {
                    let savedURL = try appModel.videoStorageService.saveTemporaryVideo(from: sourceURL, areaID: area.id)
                    area.localVideoPath = savedURL.path()
                    appModel.saveQuietly()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        }
        .sheet(item: $videoPlayerItem) { item in
            VideoPlaybackView(url: item.url)
        }
    }

    private func startVideoCapture() {
        errorMessage = nil

        if canRecordVideoWithCamera {
            videoSourceType = .camera
            isShowingCamera = true
        } else if canPickSavedVideo {
            videoSourceType = .photoLibrary
            isShowingCamera = true
            errorMessage = "Camera recording is not available in this simulator, so choose an existing video from your library."
        } else {
            errorMessage = "This device cannot record or choose videos right now."
        }
    }

    private var canRecordVideoWithCamera: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
            && UIImagePickerController.availableMediaTypes(for: .camera)?.contains(UTType.movie.identifier) == true
    }

    private var canPickSavedVideo: Bool {
        UIImagePickerController.isSourceTypeAvailable(.photoLibrary)
            && UIImagePickerController.availableMediaTypes(for: .photoLibrary)?.contains(UTType.movie.identifier) == true
    }

    private func playSavedVideo() {
        guard let localVideoPath = area.localVideoPath else {
            errorMessage = "RentProof could not find the saved video on this device."
            return
        }

        let url = URL(filePath: localVideoPath)
        guard FileManager.default.fileExists(atPath: url.path()) else {
            errorMessage = "RentProof could not find the saved video file."
            return
        }

        errorMessage = nil
        videoPlayerItem = VideoPlayerItem(url: url)
    }

    private var completedCaptureCount: Int {
        captureChecklist.filter { area.completedCaptureItems.contains($0) }.count
    }

    private func toggleCaptureItem(_ item: String) {
        if area.completedCaptureItems.contains(item) {
            area.completedCaptureItems.remove(item)
        } else {
            area.completedCaptureItems.insert(item)
        }
        appModel.saveQuietly()
    }

    private var captureChecklist: [String] {
        var items = ["Walls", "Ceiling", "Floor", "Windows", "Doors/locks", "Outlets/switches", "Existing marks or stains"]

        switch area.name.lowercased() {
        case let name where name.contains("bath"):
            items += ["Sink", "Toilet", "Shower/tub", "Tiles", "Vent/fan", "Under sink"]
        case let name where name.contains("kitchen"):
            items += ["Fridge", "Stove/oven", "Microwave", "Sink", "Cabinets/drawers", "Counters", "Dishwasher"]
        case let name where name.contains("entry") || name.contains("front"):
            items += ["Front door", "Deadbolt", "Peephole", "Mailbox/key area", "Intercom/access panel"]
        default:
            break
        }

        return items
    }
}

private struct VideoPlayerItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct VideoPlaybackView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VideoPlayer(player: AVPlayer(url: url))
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Video Evidence")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Done") {
                        dismiss()
                    }
                }
        }
    }
}
