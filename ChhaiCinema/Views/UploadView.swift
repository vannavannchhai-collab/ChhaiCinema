import SwiftUI
import PhotosUI

struct UploadView: View {
    @EnvironmentObject var store: MovieStore
    @State private var pinInput = ""
    @State private var pinError = false

    @State private var title = ""
    @State private var description = ""
    @State private var category: MovieCategory = .khmer
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var duration = "1h 45m"

    @State private var useDirectURL = false
    @State private var directVideoURL = ""
    @State private var selectedVideoItem: PhotosPickerItem?
    @State private var selectedVideoData: Data?
    @State private var selectedVideoName = ""

    @State private var selectedPosterItem: PhotosPickerItem?
    @State private var selectedPosterData: Data?
    @State private var directPosterURL = ""

    @State private var isUploading = false
    @State private var statusMessage: String?
    @State private var showSuccessAlert = false

    var body: some View {
        NavigationStack {
            if !store.isAdminUnlocked {
                adminLockView
            } else {
                uploadFormView
            }
        }
    }

    private var adminLockView: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 56))
                .foregroundColor(.red)

            Text("Admin Upload Access")
                .font(.title2.weight(.bold))

            Text("Enter your Admin PIN to upload or manage movies for viewers.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            SecureField("Admin PIN", text: $pinInput)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 220)
                .multilineTextAlignment(.center)

            if pinError {
                Text("Incorrect PIN")
                    .font(.caption)
                    .foregroundColor(.red)
            }

            Button("Unlock") {
                if pinInput == AppConfig.adminPIN {
                    pinError = false
                    store.isAdminUnlocked = true
                } else {
                    pinError = true
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("Upload")
    }

    private var uploadFormView: some View {
        Form {
            Section("Movie Info") {
                TextField("Movie / Drama Title", text: $title)
                Picker("Category", selection: $category) {
                    ForEach(MovieCategory.allCases.filter { $0 != .all }) { cat in
                        Text(cat.rawValue).tag(cat)
                    }
                }
                Stepper("Year: \(String(year))", value: $year, in: 1970...2030)
                TextField("Duration (e.g. 1h 45m)", text: $duration)
                TextField("Description / Synopsis", text: $description, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section("Video Source") {
                Picker("Source Type", selection: $useDirectURL) {
                    Text("iPhone Video").tag(false)
                    Text("Direct Video URL").tag(true)
                }
                .pickerStyle(.segmented)

                if useDirectURL {
                    TextField("https://.../movie.mp4 or .m3u8", text: $directVideoURL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } else {
                    PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                        Label(
                            selectedVideoData == nil ? "Select Video from Photos" : "Selected: \(selectedVideoName)",
                            systemImage: "video.badge.plus"
                        )
                    }
                    .onChange(of: selectedVideoItem) { newItem in
                        Task {
                            if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                selectedVideoData = data
                                selectedVideoName = "video_\(Int(Date().timeIntervalSince1970)).mp4"
                            }
                        }
                    }
                    Text("Note: Supabase Free Tier allows up to 50MB per direct upload. For full HD movies, use Direct Video URL (e.g. Cloudflare R2 / Archive.org).")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Section("Poster Image") {
                PhotosPicker(selection: $selectedPosterItem, matching: .images) {
                    Label(
                        selectedPosterData == nil ? "Select Poster from Photos" : "Poster Selected ✓",
                        systemImage: "photo.badge.plus"
                    )
                }
                .onChange(of: selectedPosterItem) { newItem in
                    Task {
                        if let data = try? await newItem?.loadTransferable(type: Data.self) {
                            selectedPosterData = data
                        }
                    }
                }

                TextField("Or paste Poster Image URL", text: $directPosterURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            if let statusMessage {
                Section {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }

            Section {
                Button {
                    Task { await handleUpload() }
                } label: {
                    if isUploading {
                        HStack {
                            ProgressView()
                            Text("Uploading...")
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Text("Publish Movie")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(isUploading || title.isEmpty)
                .listRowBackground(Color.red)
                .foregroundColor(.white)
            }
        }
        .navigationTitle("Upload Movie")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Lock") {
                    store.isAdminUnlocked = false
                    pinInput = ""
                }
            }
        }
        .alert("Published!", isPresented: $showSuccessAlert) {
            Button("OK") { resetForm() }
        } message: {
            Text("Your movie is now live for everyone to watch.")
        }
    }

    private func handleUpload() async {
        isUploading = true
        statusMessage = nil
        defer { isUploading = false }

        do {
            let finalVideoURL: String
            if useDirectURL {
                guard !directVideoURL.trimmingCharacters(in: .whitespaces).isEmpty else {
                    statusMessage = "Please enter a video URL."
                    return
                }
                finalVideoURL = directVideoURL.trimmingCharacters(in: .whitespaces)
            } else {
                guard let videoData = selectedVideoData else {
                    statusMessage = "Please select a video file."
                    return
                }
                statusMessage = "Uploading video..."
                let fileName = "vid_\(UUID().uuidString).mp4"
                finalVideoURL = try await store.uploadFile(
                    data: videoData,
                    bucket: AppConfig.videosBucket,
                    fileName: fileName,
                    contentType: "video/mp4"
                )
            }

            var finalPosterURL = directPosterURL.trimmingCharacters(in: .whitespaces)
            if let posterData = selectedPosterData {
                statusMessage = "Uploading poster..."
                let posterName = "pos_\(UUID().uuidString).jpg"
                finalPosterURL = try await store.uploadFile(
                    data: posterData,
                    bucket: AppConfig.postersBucket,
                    fileName: posterName,
                    contentType: "image/jpeg"
                )
            }

            statusMessage = "Saving movie details..."
            let payload = NewMoviePayload(
                title: title.trimmingCharacters(in: .whitespaces),
                description: description.trimmingCharacters(in: .whitespaces),
                category: category.rawValue,
                year: year,
                duration: duration.isEmpty ? "N/A" : duration,
                posterURL: finalPosterURL,
                videoURL: finalVideoURL
            )
            try await store.createMovie(payload)
            statusMessage = nil
            showSuccessAlert = true
        } catch {
            statusMessage = "Error: \(error.localizedDescription)"
        }
    }

    private func resetForm() {
        title = ""
        description = ""
        directVideoURL = ""
        directPosterURL = ""
        selectedVideoData = nil
        selectedVideoItem = nil
        selectedPosterData = nil
        selectedPosterItem = nil
    }
}
