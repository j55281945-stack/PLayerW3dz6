import SwiftUI

struct RootView: View {
    @EnvironmentObject var client: ServerClient
    @State private var showWelcome = true

    var body: some View {
        ZStack {
            BackgroundBlobs()

            if showWelcome {
                WelcomeView {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        showWelcome = false
                    }
                }
                .transition(.opacity)
            } else {
                // TabView در iOS 26 به صورت خودکار از Liquid Glass برای نوار پایین استفاده می‌کند
                TabView {
                    Tab("موزیک", systemImage: "music.note") {
                        PlayerView()
                    }
                    Tab("کنترل", systemImage: "desktopcomputer") {
                        PCControlView()
                    }
                    Tab("ارسال", systemImage: "icloud.and.arrow.up") {
                        FileTransferView()
                    }
                }
                .tint(.white)
                .onAppear { client.startPolling() }
                .transition(.opacity)
            }
        }
    }
}

/// پس‌زمینه‌ی حباب‌های رنگی که از پشت شیشه دیده می‌شوند
struct BackgroundBlobs: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.04, blue: 0.06).ignoresSafeArea()

            Circle()
                .fill(Color(red: 0.37, green: 0.36, blue: 0.9))
                .frame(width: 380, height: 380)
                .offset(x: -140, y: animate ? -260 : -320)
                .blur(radius: 60)

            Circle()
                .fill(Color(red: 1.0, green: 0.18, blue: 0.33))
                .frame(width: 440, height: 440)
                .offset(x: 160, y: animate ? 420 : 470)
                .blur(radius: 60)

            Circle()
                .fill(Color(red: 0.2, green: 0.68, blue: 0.9))
                .frame(width: 300, height: 300)
                .offset(x: -100, y: 60)
                .scaleEffect(animate ? 1.15 : 1.0)
                .blur(radius: 60)
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

struct WelcomeView: View {
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            ZStack {
                Circle()
                    .fill(.clear)
                    .frame(width: 120, height: 120)
                    .glassEffect(.regular, in: .circle)
                Image(systemName: "play.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(.white)
            }

            Text("Ashi Player")
                .font(.system(size: 34, weight: .heavy))
                .foregroundStyle(.white)

            Text("پخش موزیک، کنترل سیستم و ارسال فایل، همه از یک‌جا.")
                .font(.system(size: 15, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
                .padding(.horizontal, 40)

            Button(action: onStart) {
                HStack(spacing: 8) {
                    Text("ورود به سیستم")
                        .font(.system(size: 16, weight: .bold))
                    Image(systemName: "arrow.left")
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 16)
            }
            .glassEffect(.regular.interactive(), in: .capsule)
        }
    }
}
