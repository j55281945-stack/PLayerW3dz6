import SwiftUI

struct PCControlView: View {
    @EnvironmentObject var client: ServerClient
    @State private var pendingAction: (action: String, title: String, message: String)?
    @State private var showConfirm = false
    @State private var busy = false

    private let actions: [(action: String, title: String, desc: String, icon: String, tint: Color)] = [
        ("sleep", "حالت اسلیپ", "سیستم را به خواب می‌برد", "moon.fill", .purple),
        ("restart", "ری‌استارت", "سیستم پس از ۵ ثانیه ری‌استارت می‌شود", "arrow.clockwise", .cyan),
        ("shutdown", "خاموش کردن", "سیستم پس از ۵ ثانیه خاموش می‌شود", "power", .red),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 16) {
                Text("CONTROL CENTER")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white.opacity(0.5))
                    .kerning(3)

                Text("کنترل پیسی")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(.white)

                Text("دستورات مستقیم به سیستم شما ارسال می‌شود.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.bottom, 8)

                ForEach(actions, id: \.action) { item in
                    Button {
                        pendingAction = (item.action, item.title, item.desc)
                        showConfirm = true
                    } label: {
                        HStack(spacing: 14) {
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(item.desc)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white.opacity(0.5))
                            }
                            ZStack {
                                Circle().fill(item.tint.opacity(0.3))
                                Image(systemName: item.icon)
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 48, height: 48)
                        }
                        .padding(18)
                    }
                    .disabled(busy)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
                }

                Button("لغو خاموشی/ری‌استارت زمان‌بندی‌شده") {
                    Task { try? await client.systemAction("cancel") }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 40)
        }
        .scrollContentBackground(.hidden)
        .confirmationDialog(
            pendingAction?.title ?? "",
            isPresented: $showConfirm,
            titleVisibility: .visible
        ) {
            Button(pendingAction?.title ?? "تأیید", role: .destructive) {
                guard let action = pendingAction else { return }
                busy = true
                Task {
                    try? await client.systemAction(action.action)
                    busy = false
                }
            }
            Button("انصراف", role: .cancel) {}
        } message: {
            Text(pendingAction?.message ?? "")
        }
    }
}
