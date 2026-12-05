import SwiftUI
import UniformTypeIdentifiers

struct PlayerView: View {
    @EnvironmentObject var client: ServerClient
    @State private var showPicker = false
    @State private var sliderPosition: Double = 0
    @State private var isSliding = false

    private let allowedAudioTypes: [UTType] = [
        .audio,
        .mp3,
        .wav,
        .aiff,
        .mpeg4Audio,
        .item
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                // نوار وضعیت بالای صفحه
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(client.isConnected ? Color.green : Color.orange)
                            .frame(width: 7, height: 7)
                        Text(client.isConnected ? client.serverIP : "آفلاین")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassEffect(.regular, in: .capsule)

                    Spacer()

                    Text("NOW PLAYING")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.5))
                        .kerning(2.5)
                }
                .padding(.top, 10)

                artwork

                VStack(spacing: 5) {
                    Text(trackTitle)
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(client.status.is_playing ? "در حال پخش روی پیسی • Lossless" : "آماده پخش • Desktop")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }

                // اسلایدر زمان
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { isSliding ? sliderPosition : client.status.position },
                            set: { sliderPosition = $0 }
                        ),
                        in: 0...max(client.status.duration, 1),
                        onEditingChanged: { editing in
                            isSliding = editing
                            if !editing {
                                Task { await client.seek(to: sliderPosition) }
                            }
                        }
                    )
                    .tint(.white)

                    HStack {
                        Text(formatTime(client.status.position))
                        Spacer()
                        Text("-" + formatTime(max(0, client.status.duration - client.status.position)))
                    }
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
                }

                // دکمه‌های کنترل
                HStack(spacing: 38) {
                    Button {
                        Task { await client.seek(to: 0) }
                    } label: {
                        Image(systemName: "backward.end.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)

                    Button {
                        Task { await client.togglePause() }
                    } label: {
                        Image(systemName: client.status.is_playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                            .frame(width: 78, height: 78)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)

                    Button {
                        Task { await client.seek(to: min(client.status.duration, client.status.position + 15)) }
                    } label: {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 24))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)
                }
                .padding(.vertical, 4)

                // اسلایدر ولوم
                HStack(spacing: 12) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                    Slider(
                        value: Binding(
                            get: { client.status.volume },
                            set: { newValue in Task { await client.setVolume(newValue) } }
                        ),
                        in: 0...1
                    )
                    .tint(.white)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .glassEffect(.regular, in: .rect(cornerRadius: 20))

                // دکمه انتخاب و ارسال موزیک
                Button {
                    showPicker = true
                } label: {
                    HStack(spacing: 10) {
                        if client.isLoading {
                            ProgressView()
                                .tint(.white)
                            Text("در حال ارسال به پیسی...")
                        } else {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18))
                            Text("انتخاب و پخش موزیک")
                        }
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .disabled(client.isLoading)
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 40)
        }
        .scrollContentBackground(.hidden)
        .fileImporter(
            isPresented: $showPicker,
            allowedContentTypes: allowedAudioTypes,
            allowsMultipleSelection: false
        ) { result in
            showPicker = false
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                Task {
                    await client.playFile(at: url)
                }
            case .failure(let error):
                client.errorMessage = "خطا در انتخاب فایل: \(error.localizedDescription)"
            }
        }
        .alert("خطا", isPresented: Binding(
            get: { client.errorMessage != nil },
            set: { if !$0 { client.errorMessage = nil } }
        )) {
            Button("باشه", role: .cancel) {}
        } message: {
            Text(client.errorMessage ?? "")
        }
    }

    private var trackTitle: String {
        let name = client.status.track_name
        if let dot = name.lastIndex(of: ".") {
            return String(name[name.startIndex..<dot])
        }
        return name
    }

    @ViewBuilder
    private var artwork: some View {
        ZStack {
            if let url = client.coverURL, client.isConnected {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        defaultArtworkIcon
                    }
                }
            } else {
                defaultArtworkIcon
            }
        }
        .frame(width: 255, height: 255)
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
        .scaleEffect(client.status.is_playing ? 1.02 : 0.98)
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: client.status.is_playing)
        .shadow(color: .black.opacity(0.45), radius: 28, y: 18)
    }

    private var defaultArtworkIcon: some View {
        VStack(spacing: 10) {
            Image(systemName: "music.note")
                .font(.system(size: 74, weight: .light))
                .foregroundStyle(.white.opacity(0.25))
        }
    }

    private func formatTime(_ secs: Double) -> String {
        guard secs.isFinite, secs >= 0 else { return "00:00" }
        let m = Int(secs) / 60
        let s = Int(secs) % 60
        return String(format: "%02d:%02d", m, s)
    }
}