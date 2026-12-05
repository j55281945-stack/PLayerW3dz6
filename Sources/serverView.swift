import SwiftUI

struct ServerView: View {
    @EnvironmentObject var client: ServerClient
    @State private var ipInput: String = ""
    @State private var portInput: String = ""
    @State private var isTesting = false
    @State private var testFeedback: (ok: Bool, text: String)?
    @FocusState private var focusedField: Field?

    enum Field { case ip, port }

    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: 18) {
                VStack(alignment: .trailing, spacing: 4) {
                    Text("SERVER NODE")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.5))
                        .kerning(3)

                    Text("مدیریت سرور")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(.white)
                }

                // کارت وضعیت زنده اتصال
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "bolt.horizontal.fill")
                                .font(.system(size: 11))
                            Text(client.pingMs != nil ? "\(client.pingMs!) ms" : "-- ms")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(client.isConnected ? .green : .white.opacity(0.4))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.08), in: Capsule())

                        Text(client.baseURL)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.45))
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(client.isConnected ? "متصل به پیسی" : "عدم اتصال")
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundStyle(.white)

                        Text(client.isConnected ? "آماده دریافت دستور و پخش" : "سرور پایتون در دسترس نیست")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                    }

                    ZStack {
                        Circle()
                            .fill((client.isConnected ? Color.green : Color.red).opacity(0.25))
                            .frame(width: 48, height: 48)
                        Circle()
                            .fill(client.isConnected ? Color.green : Color.red)
                            .frame(width: 14, height: 14)
                            .shadow(color: client.isConnected ? .green : .red, radius: 8)
                    }
                }
                .padding(20)
                .glassEffect(.regular, in: .rect(cornerRadius: 28))

                // کارت تنظیمات IP و Port
                VStack(alignment: .trailing, spacing: 14) {
                    Text("پیکربندی شبکه محلی")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))

                    HStack(spacing: 12) {
                        // فیلد پورت
                        VStack(alignment: .trailing, spacing: 6) {
                            Text("PORT")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.45))
                                .kerning(1.5)

                            TextField("5000", text: $portInput)
                                .keyboardType(.numberPad)
                                .focused($focusedField, equals: .port)
                                .font(.system(size: 16, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 14)
                                .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                        }
                        .frame(width: 92)

                        // فیلد IPv4
                        VStack(alignment: .trailing, spacing: 6) {
                            Text("IPV4 ADDRESS")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(.white.opacity(0.45))
                                .kerning(1.5)

                            HStack {
                                Image(systemName: "server.rack")
                                    .foregroundStyle(.white.opacity(0.45))
                                TextField("192.168.1.92", text: $ipInput)
                                    .keyboardType(.numbersAndPunctuation)
                                    .autocorrectionDisabled()
                                    .focused($focusedField, equals: .ip)
                                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                        }
                    }

                    if let feedback = testFeedback {
                        HStack(spacing: 6) {
                            Spacer()
                            Text(feedback.text)
                                .font(.system(size: 12, weight: .semibold))
                            Image(systemName: feedback.ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        }
                        .foregroundStyle(feedback.ok ? .green : .orange)
                        .padding(.top, 2)
                    }

                    Button {
                        focusedField = nil
                        saveAndTest()
                    } label: {
                        HStack(spacing: 8) {
                            if isTesting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                                Text("ذخیره و تست اتصال")
                            }
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                    }
                    .disabled(isTesting)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
                }
                .padding(20)
                .glassEffect(.regular, in: .rect(cornerRadius: 28))

                // کارت راهنمای سریع
                VStack(alignment: .trailing, spacing: 8) {
                    Label("نکات اتصال پایدار", systemImage: "info.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))

                    Text("• آیفون و کامپیوتر باید به یک مودم یا هات‌اسپات متصل باشند.\n• در ویندوز دستور ipconfig را بزنید و آدرس IPv4 را اینجا وارد کنید.\n• مطمئن شوید فایروال ویندوز پورت ۵۰۰۰ را مسدود نکرده باشد.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.trailing)
                        .lineSpacing(5)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(18)
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .scrollContentBackground(.hidden)
        .onAppear {
            ipInput = client.serverIP
            portInput = client.serverPort
        }
    }

    private func saveAndTest() {
        let trimmedIP = ipInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPort = portInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedIP.isEmpty { client.serverIP = trimmedIP }
        client.serverPort = trimmedPort.isEmpty ? "5000" : trimmedPort

        isTesting = true
        testFeedback = nil
        Task {
            let ok = await client.testConnection()
            isTesting = false
            testFeedback = ok
                ? (true, "اتصال با موفقیت برقرار شد (\(client.pingMs ?? 1)ms)")
                : (false, "پاسخی از سرور دریافت نشد")
        }
    }
}