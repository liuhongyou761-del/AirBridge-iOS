import Foundation
import SwiftUI
import UIKit

@MainActor
final class SyncEngine: ObservableObject {
    @Published var serverText: String
    @Published var codeText: String = ""
    @Published var nameText: String
    @Published var autoSave: Bool {
        didSet { defaults.set(autoSave, forKey: "autoSave") }
    }
    @Published var keepAwake: Bool {
        didSet { UIApplication.shared.isIdleTimerDisabled = keepAwake }
    }
    @Published var status: String = "还没绑定"
    @Published var savedCount: Int = 0
    @Published var busy: Bool = false
    @Published var lastSaved: String = ""

    private let defaults = UserDefaults.standard
    private var token: String
    private var deviceID: String
    private var saved: Set<String>
    private var timer: Timer?
    private var running = false

    init() {
        serverText = defaults.string(forKey: "server") ?? "http://192.168.1.2:8899"
        nameText = defaults.string(forKey: "deviceName") ?? "我的 iPhone"
        token = defaults.string(forKey: "token") ?? ""
        deviceID = defaults.string(forKey: "deviceID") ?? ""
        autoSave = defaults.object(forKey: "autoSave") as? Bool ?? true
        keepAwake = defaults.bool(forKey: "keepAwake")
        saved = Set(defaults.stringArray(forKey: "saved") ?? [])
        savedCount = saved.count
        if isPaired {
            status = "已绑定，等待接收视频…"
            start()
        }
    }

    var isPaired: Bool { !token.isEmpty && !deviceID.isEmpty }

    var deviceIDValue: String { deviceID }

    private var client: APIClient? {
        guard let base = normalizedURL(), !token.isEmpty else { return nil }
        return APIClient(base: base, token: token)
    }

    func normalizedURL() -> URL? {
        var text = serverText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.lowercased().hasPrefix("http://") && !text.lowercased().hasPrefix("https://") {
            text = "http://" + text
        }
        if text.hasSuffix("/") { text.removeLast() }
        guard var components = URLComponents(string: text) else { return nil }
        if components.port == nil { components.port = 8899 }
        guard let url = components.url else { return nil }
        return url
    }

    func pair() async {
        guard !busy else { return }
        let code = codeText.filter(\.isNumber)
        guard code.count == 6 else {
            status = "请输入 6 位配对码"
            return
        }
        guard let base = normalizedURL() else {
            status = "电脑地址不正确"
            return
        }
        busy = true
        defer { busy = false }
        status = "正在绑定…"
        do {
            let name = nameText.trimmingCharacters(in: .whitespaces) 
            let response = try await Pairing.pair(base: base, code: code, name: name.isEmpty ? "我的 iPhone" : name)
            token = response.token
            deviceID = response.device.id
            nameText = response.device.name
            serverText = base.absoluteString
            persist()
            status = "已绑定，等待接收视频…"
            start()
            _ = await PhotoSaver.requestAccess()
        } catch {
            status = error.localizedDescription
        }
    }

    func start() {
        guard !running else { return }
        running = true
        Task { _ = await PhotoSaver.requestAccess() }
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        Task { await sync() }
    }

    func stop() {
        running = false
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard autoSave, !busy, isPaired else { return }
        Task { await sync() }
    }

    func syncNow() {
        guard !busy, isPaired else { return }
        Task { await sync() }
    }

    private func sync() async {
        guard !busy, let client = client else { return }
        busy = true
        defer { busy = false }
        do {
            let files = try await client.files()
            let pending = files.filter { file in
                let kind = file.kind ?? ""
                guard kind == "video" || kind == "image" else { return false }
                guard file.from != deviceID else { return false }
                guard file.to == deviceID || file.to == "all" else { return false }
                return !saved.contains("\(file.name)#\(Int(file.mtime ?? 0))")
            }
            guard !pending.isEmpty else {
                status = "已连接 · 等待新视频"
                return
            }
            for file in pending.prefix(6) {
                status = "正在保存：\(file.name)"
                let local = try await client.download(file.name)
                defer { try? FileManager.default.removeItem(at: local) }
                let isVideo = (file.kind ?? "video") == "video"
                do {
                    try await PhotoSaver.save(url: local, isVideo: isVideo)
                    saved.insert("\(file.name)#\(Int(file.mtime ?? 0))")
                    savedCount = saved.count
                    lastSaved = file.name
                    persist()
                } catch {
                    status = "保存失败：\(error.localizedDescription)"
                    return
                }
            }
            status = "已保存 \(pending.count) 个，等待新视频…"
        } catch {
            status = "连接失败：\(error.localizedDescription)"
        }
    }

    func unbind() async {
        if let client = client {
            await client.unbind(deviceID: deviceID)
        }
        stop()
        token = ""
        deviceID = ""
        defaults.removeObject(forKey: "token")
        defaults.removeObject(forKey: "deviceID")
        status = "已解除绑定"
    }

    private func persist() {
        defaults.set(serverText, forKey: "server")
        defaults.set(nameText, forKey: "deviceName")
        defaults.set(token, forKey: "token")
        defaults.set(deviceID, forKey: "deviceID")
        defaults.set(Array(saved), forKey: "saved")
    }
}
