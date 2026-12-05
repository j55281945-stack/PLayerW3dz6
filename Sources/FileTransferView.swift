import SwiftUI
import UniformTypeIdentifiers

struct FileTransferView: View {
    @EnvironmentObject var client: ServerClient
    @State private var showPicker = false
    @State private var uploading = false
    @State private var progress: Double = 0
    @State private var lastUploaded: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 16) {
                Text("FILE TRANSFER")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white.opacity(0.5))
                    .kerning(3)

                Text("ارسال فایل")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(.white)

                Text("انتقال مستقیم و بدون فشرده‌سازی اضافه به پیسی.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.bottom, 8)

                ZStack {
                    if uploading {
                        VStack(spacing: 14) {
                            ProgressView()
                                .tint(.white)
                            Text("\(Int(progress * 100))٪ ارسال شد")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                            ProgressView(value: progress)
                                .tint(.white)
                                .frame(width: 180)
                        }
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "icloud.and.arrow.up")
                                .font(.system(size: 50))
                                .foregroundStyle(.white.opacity(0.6))
                            Text("فایل خود را انتخاب کنید")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                            if let lastUploaded {
                                Text("آخرین ارسال: \(lastUploaded)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .glassEffect(.regular, in: .rect(cornerRadius: 28))

                Button {
                    showPicker = true
                } label: {
                    Label("انتخاب و ارسال فایل", systemImage: "doc.badge.arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .disabled(uploading)
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 40)
        }
        .scrollContentBackground(.hidden)
        .fileImporter(isPresented: $showPicker, allowedContentTypes: [.item]) { result in
            guard case .success(let url) = result else { return }
            uploading = true
            progress = 0
            Task {
                do {
                    try await client.uploadFile(at: url) { value in
                        Task { @MainActor in progress = value }
                    }
                    lastUploaded = url.lastPathComponent
                } catch {
                    // می‌توان اینجا Alert خطا نشان داد
                }
                uploading = false
                progress = 0
            }
        }
    }
}
