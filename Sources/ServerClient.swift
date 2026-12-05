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
    @Published var status = PlayerStatus(is_playing: false, track_name: "هیچ موزیکی در حال پخش نیست", duration: 0, position: 0, volume: 0.7)
    @Published var isLoading = false

    private var pollTask: Task<Void, Never>?

    init() {
        self.serverIP = UserDefaults.standard.string(forKey: "serverIP") ?? "192.168.1.92"
    }

    var baseURL: String { "http://\(serverIP):5000" }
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
        guard let url = URL(string: "\(baseURL)/status") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(PlayerStatus.self, from: data)
            self.status = decoded
        } catch {
            // سرور در دسترس نیست؛ بی‌صدا رد می‌شویم تا UI قفل نشود
        }
    }

    func togglePause() async {
        guard let url = URL(string: "\(baseURL)/toggle_pause") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try? await URLSession.shared.data(for: req)
        await refreshStatus()
    }

    func seek(to position: Double) async {
        guard let url = URL(string: "\(baseURL)/seek") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["position": position])
        _ = try? await URLSession.shared.data(for: req)
    }

    func setVolume(_ value: Double) async {
        guard let url = URL(string: "\(baseURL)/volume") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["volume": value])
        _ = try? await URLSession.shared.data(for: req)
    }

    func playFile(at fileURL: URL) async throws {
        isLoading = true
        defer { isLoading = false }
        let accessed = fileURL.startAccessingSecurityScopedResource()
        defer { if accessed { fileURL.stopAccessingSecurityScopedResource() } }

        let data = try Data(contentsOf: fileURL)
        let base64 = data.base64EncodedString()
        guard let url = URL(string: "\(baseURL)/play") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "filename": fileURL.lastPathComponent,
            "data": base64,
        ])
        _ = try await URLSession.shared.data(for: req)
        await refreshStatus()
    }

    /// آپلود عمومی با multipart/form-data — بدون سربار Base64
    func uploadFile(at fileURL: URL, progress: @escaping (Double) -> Void) async throws {
        let accessed = fileURL.startAccessingSecurityScopedResource()
        defer { if accessed { fileURL.stopAccessingSecurityScopedResource() } }

        guard let url = URL(string: "\(baseURL)/upload") else { return }
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        let fileData = try Data(contentsOf: fileURL)
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileURL.lastPathComponent)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let delegate = UploadProgressDelegate(progress: progress)
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        req.httpBody = body
        _ = try await session.data(for: req)
    }

    func systemAction(_ action: String) async throws {
        guard let url = URL(string: "\(baseURL)/system/\(action)") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try await URLSession.shared.data(for: req)
    }
}

private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate {
    let progress: (Double) -> Void
    init(progress: @escaping (Double) -> Void) { self.progress = progress }

    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return }
        progress(Double(totalBytesSent) / Double(totalBytesExpectedToSend))
    }
}
