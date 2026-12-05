import Foundation
import Combine

struct PlayerStatus: Decodable {
    var is_playing: Bool
    var track_name: String
    var duration: Double
    var position: Double
    var volume: Double
}

@MainActor
final class ServerClient: ObservableObject {
    @Published var serverIP: String {
        didSet { UserDefaults.standard.set(serverIP, forKey: "serverIP") }
    }
    @Published var serverPort: String {
        didSet { UserDefaults.standard.set(serverPort, forKey: "serverPort") }
    }
    @Published var status = PlayerStatus(
        is_playing: false,
        track_name: "هیچ موزیکی در حال پخش نیست",
        duration: 0,
        position: 0,
        volume: 0.7
    )
    @Published var isConnected = false
    @Published var pingMs: Int? = nil
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    private var pollTask: Task<Void, Never>?
    private let session: URLSession

    init() {
        self.serverIP = UserDefaults.standard.string(forKey: "serverIP") ?? "192.168.1.92"
        self.serverPort = UserDefaults.standard.string(forKey: "serverPort") ?? "5000"

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 4
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    var baseURL: String {
        let cleanIP = serverIP.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPort = serverPort.trimmingCharacters(in: .whitespacesAndNewlines)
        return "http://\(cleanIP):\(cleanPort.isEmpty ? "5000" : cleanPort)"
    }

    var coverURL: URL? {
        guard let encoded = status.track_name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "\(baseURL)/cover?t=\(encoded)")
    }

    func startPolling() {
        stopPolling()
        pollTask = Task {
            while !Task.isCancelled {
                await refreshStatus()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refreshStatus() async {
        guard let url = URL(string: "\(baseURL)/status") else {
            isConnected = false
            pingMs = nil
            return
        }
        let start = Date()
        do {
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                let decoded = try JSONDecoder().decode(PlayerStatus.self, from: data)
                self.status = decoded
                self.isConnected = true
                self.pingMs = max(1, Int(Date().timeIntervalSince(start) * 1000))
            } else {
                self.isConnected = false
                self.pingMs = nil
            }
        } catch {
            self.isConnected = false
            self.pingMs = nil
        }
    }

    func testConnection() async -> Bool {
        await refreshStatus()
        return isConnected
    }

    func togglePause() async {
        guard let url = URL(string: "\(baseURL)/toggle_pause") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try? await session.data(for: req)
        await refreshStatus()
    }

    func seek(to position: Double) async {
        guard let url = URL(string: "\(baseURL)/seek") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["position": position])
        _ = try? await session.data(for: req)
    }

    func setVolume(_ value: Double) async {
        guard let url = URL(string: "\(baseURL)/volume") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["volume": value])
        _ = try? await session.data(for: req)
    }

    /// کپی امن فایل انتخاب‌شده از Files به پوشه موقت و ارسال به سرور
    func playFile(at fileURL: URL) async {
        isLoading = true
        defer { isLoading = false }

        do {
            let tempURL = try copyToTemp(from: fileURL)
            defer { try? FileManager.default.removeItem(at: tempURL) }

            let data = try Data(contentsOf: tempURL)
            let base64 = data.base64EncodedString()

            guard let url = URL(string: "\(baseURL)/play") else {
                throw URLError(.badURL)
            }

            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 30
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "filename": fileURL.lastPathComponent,
                "data": base64,
            ])

            let (_, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }

            await refreshStatus()
        } catch {
            self.errorMessage = "ارسال موزیک ناموفق بود. اتصال به سرور (\(serverIP)) را بررسی کنید."
        }
    }

    func uploadFile(at fileURL: URL, progress: @escaping (Double) -> Void) async throws {
        let tempURL = try copyToTemp(from: fileURL)
        defer { try? FileManager.default.removeItem(at: tempURL) }

        guard let url = URL(string: "\(baseURL)/upload") else {
            throw URLError(.badURL)
        }

        let boundary = "Boundary-\(UUID().uuidString)"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 120
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let fileData = try Data(contentsOf: tempURL)
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let delegate = UploadProgressDelegate(progress: progress)
        let uploadSession = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        req.httpBody = body

        let (_, response) = try await uploadSession.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    func systemAction(_ action: String) async throws {
        guard let url = URL(string: "\(baseURL)/system/\(action)") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try await session.data(for: req)
    }

    private func copyToTemp(from sourceURL: URL) throws -> URL {
        let accessed = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessed { sourceURL.stopAccessingSecurityScopedResource() } }

        let tempDir = FileManager.default.temporaryDirectory
        let destURL = tempDir.appendingPathComponent("\(UUID().uuidString)_\(sourceURL.lastPathComponent)")
        if FileManager.default.fileExists(atPath: destURL.path) {
            try FileManager.default.removeItem(at: destURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destURL)
        return destURL
    }
}

private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate {
    let progress: (Double) -> Void
    init(progress: @escaping (Double) -> Void) { self.progress = progress }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard totalBytesExpectedToSend > 0 else { return }
        progress(Double(totalBytesSent) / Double(totalBytesExpectedToSend))
    }
}