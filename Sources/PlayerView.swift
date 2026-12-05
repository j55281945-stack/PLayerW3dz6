import SwiftUI
import UniformTypeIdentifiers

struct PlayerView: View {
    @EnvironmentObject var client: ServerClient
    @State private var showPicker = false
    @State private var sliderPosition: Double = 0
    @State private var isSliding = false

    private let audioTypes: [UTType] = [
        .audio,
        .mp3,
        .mpeg4Audio,
        .wav,
        .aiff,
        .data
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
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
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .glassEffect(.regular, in: .capsule)

                    Spacer()

                    Text("NOW PLAYING")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.5))
                        .kerning(2.2)
                }
                .padding(.top, 8)

                artwork

                // عنوان و وضعیت (کوچک و متناسب)
                VStack(spacing: 3) {
                    Text(trackTitle)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                    Text(client.status.is_playing ? "در حال پخش روی پیسی • Lossless" : "آماده پخش • Desktop")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }

                // اسلایدر زمان (ظریف و جمع‌وجور)
                VStack(spacing: 2) {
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
                    .controlSize(.mini)
                    .tint(.white)

                    HStack {
                        Text(formatTime(client.status.position))
                        Spacer()
                        Text("-" + formatTime(max(0, client.status.duration - client.status.position)))
                    }
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.horizontal, 6)

                // دکمه‌های کنترل
                HStack(spacing: 34) {
                    Button {
                        Task { await client.seek(to: 0) }
                    } label: {
                        Image(systemName: "backward.end.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)

                    Button {
                        Task { await client.togglePause() }
                    } label: {
                        Image(systemName: client.status.is_playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                            .frame(width: 68, height: 68)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)

                    Button {
                        Task { await client.seek(to: min(client.status.duration, client.status.position + 15)) }
                    } label: {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)
                }
                .padding(.vertical, 2)

                // باکس ولوم (باریک و کوچک)
                HStack(spacing: 10) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                    Slider(
                        value: Binding(
                            get: { client.status.volume },
                            set: { newValue in Task { await client.setVolume(newValue) } }
                        ),
                        in: 0...1
                    )
                    .controlSize(.mini)
                    .tint(.white)
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
                .padding(.horizontal, 12)

                // دکمه انتخاب موزیک (جمع‌وجور و کپسولی)
                Button {
                    showPicker = true
                } label: {
                    HStack(spacing: 8) {
                        if client.isLoading {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                            Text("در حال ارسال...")
                        } else {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 15))
                            Text("انتخاب و پخش موزیک")
                        }
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 11)
                }
                .disabled(client.isLoading)
                .glassEffect(.regular.interactive(), in: .capsule)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 30)
        }
        .scrollContentBackground(.hidden)
        .sheet(isPresented: $showPicker) {
            DocumentPicker(contentTypes: audioTypes) { url in
                Task {
                    await client.playFile(at: url)
                }
            }
            .ignoresSafeArea()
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
        .frame(width: 220, height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .scaleEffect(client.status.is_playing ? 1.02 : 0.98)
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: client.status.is_playing)
        .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
    }

    private var defaultArtworkIcon: some View {
        Image(systemName: "music.note")
            .font(.system(size: 64, weight: .light))
            .foregroundStyle(.white.opacity(0.25))
    }

    private func formatTime(_ secs: Double) -> String {
        guard secs.isFinite, secs >= 0 else { return "00:00" }
        let m = Int(secs) / 60
        let s = Int(secs) % 60
        return String(format: "%02d:%02d", m, s)
    }
}