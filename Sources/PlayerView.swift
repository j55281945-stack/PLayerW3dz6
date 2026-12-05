import SwiftUI
import UniformTypeIdentifiers

struct PlayerView: View {
    @EnvironmentObject var client: ServerClient
    @State private var showPicker = false
    @State private var sliderPosition: Double = 0
    @State private var isSliding = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Text("NOW PLAYING")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.5))
                        .kerning(3)
                        .padding(.top, 12)

                    artwork

                    VStack(spacing: 4) {
                        Text(trackTitle)
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("High-Res Audio • Desktop")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }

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
                            Text("-" + formatTime(client.status.duration - client.status.position))
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                    }

                    HStack(spacing: 46) {
                        Image(systemName: "backward.end.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)

                        Button {
                            Task { await client.togglePause() }
                        } label: {
                            Image(systemName: client.status.is_playing ? "pause.fill" : "play.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white)
                                .frame(width: 72, height: 72)
                        }
                        .glassEffect(.regular.interactive(), in: .circle)

                        Image(systemName: "forward.end.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                    }
                    .padding(.vertical, 6)

                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill").foregroundStyle(.white.opacity(0.5))
                        Slider(
                            value: Binding(
                                get: { client.status.volume },
                                set: { newValue in Task { await client.setVolume(newValue) } }
                            ),
                            in: 0...1
                        )
                        .tint(.white)
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(.white.opacity(0.5))
                    }

                    Button {
                        showPicker = true
                    } label: {
                        Label("افزودن موزیک", systemImage: "plus.circle.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 40)
            }
            .scrollContentBackground(.hidden)
        }
        .fileImporter(isPresented: $showPicker, allowedContentTypes: [.audio]) { result in
            guard case .success(let url) = result else { return }
            Task {
                try? await client.playFile(at: url)
            }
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
            if let url = client.coverURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 80))
                            .foregroundStyle(.white.opacity(0.2))
                    }
                }
            }
        }
        .frame(width: 260, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .shadow(color: .black.opacity(0.4), radius: 25, y: 20)
    }

    private func formatTime(_ secs: Double) -> String {
        guard secs.isFinite, secs >= 0 else { return "00:00" }
        let m = Int(secs) / 60
        let s = Int(secs) % 60
        return String(format: "%02d:%02d", m, s)
    }
}
