//
//  TunnelManager.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import Combine
import Foundation
import NetworkExtension

final class TunnelManager: ObservableObject {
    static let shared = TunnelManager()

    @Published private(set) var status: NEVPNStatus = .disconnected
    @Published private(set) var isReady: Bool = false
    @Published private(set) var coreRunning: Bool = false
    @Published private(set) var lastError: String?
    @Published private(set) var pendingReconnect: Bool = false
    private(set) var isInstalled: Bool = false
    private var manager: NETunnelProviderManager?
    private var statusObserver: AnyCancellable?
    private var loadTask: Task<Void, Never>?
    
    private var didConnect: Bool = false
    
    private var transitionTimeoutTask: Task<Void, Never>?
    private var reconnectTask: Task<Void, Never>?
    private static let transitionTimeoutNanos: UInt64 = 30 * 1_000_000_000

    private init() {
        setupStatusObserver()
        loadTask = Task { await reload() }
    }

    func ensureLoaded() async {
        await loadTask?.value
    }

    func reload() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            let installed = managers.first(where: {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == EVCore.Identifier.networkExtension
            }) ?? managers.first
            let m = installed ?? NETunnelProviderManager()
            self.manager = m
            self.isInstalled = installed != nil
            self.status = m.connection.status
            self.isReady = true
            if m.connection.status == .connected {
                self.didConnect = true
                queryCoreStatus()
            }
        } catch {
            self.lastError = error.localizedDescription
            self.isReady = true
        }
    }

    func setEnabled(_ on: Bool, configuration: Configuration?) async {
        guard let configuration else {
            lastError = "No configuration is active."
            return
        }
        do {
            if on {
                try await start(configuration: configuration)
            } else {
                try await stop()
            }
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    func start(configuration: Configuration) async throws {
        didConnect = false
        let m = try await ensureManager(
            coreType: configuration.coreType,
            configID: configuration.id
        )
        try m.connection.startVPNTunnel()
    }

    func stop() async throws {
        pendingReconnect = false
        try await disableTunnel()
    }

    // MARK: - Awaitable control

    nonisolated enum ControlError: LocalizedError {
        case failed(String?)
        case timedOut

        var errorDescription: String? {
            switch self {
            case .failed(let message): return message ?? String(localized: "The tunnel failed to connect.")
            case .timedOut: return String(localized: "The tunnel did not respond in time.")
            }
        }
    }

    var runningConfigurationID: UUID? {
        guard status.isActive,
              let proto = manager?.protocolConfiguration as? NETunnelProviderProtocol,
              let raw = proto.providerConfiguration?["configID"] as? String else { return nil }
        return UUID(uuidString: raw)
    }

    func connectAndWait(configuration: Configuration, timeout: TimeInterval = 25) async throws {
        await ensureLoaded()
        var sawActive = status.isActive
        if !sawActive {
            lastError = nil
            try await start(configuration: configuration)
        }
        let started = Date()
        while Date().timeIntervalSince(started) < timeout {
            switch status {
            case .connected:
                if coreRunning { return }
                sawActive = true
            case .connecting, .reasserting, .disconnecting:
                sawActive = true
            default:
                if sawActive || Date().timeIntervalSince(started) > 5 {
                    throw ControlError.failed(lastError)
                }
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        throw ControlError.timedOut
    }

    func disconnectAndWait(timeout: TimeInterval = 15) async throws {
        await ensureLoaded()
        try await stop()
        let started = Date()
        while status.isActive {
            guard Date().timeIntervalSince(started) < timeout else { throw ControlError.timedOut }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    
    func reconnect() async {
        guard manager != nil, status.isActive else { return }
        do {
            pendingReconnect = true
            try await disableTunnel()
        } catch {
            pendingReconnect = false
            lastError = error.localizedDescription
        }
    }
    
    func reconnectSoon() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            await self?.reconnect()
        }
    }
    
    func applyAlwaysOn(_ enabled: Bool) async {
        if status.isActive {
            await reconnect()
            return
        }
        
        guard !enabled else { return }
        
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            guard let m = managers.first(where: {
                ($0.protocolConfiguration as? NETunnelProviderProtocol)?
                    .providerBundleIdentifier == EVCore.Identifier.networkExtension
            }), m.isOnDemandEnabled else { return }
            m.isOnDemandEnabled = false
            m.onDemandRules = nil
            try await m.saveToPreferences()
            manager = m
        } catch {
            lastError = error.localizedDescription
        }
    }

    func clearLastError() {
        lastError = nil
    }

    // MARK: - Provider messages

    nonisolated enum MessageError: LocalizedError {
        case notConnected
        case timedOut
        case invalidResponse
        case provider(String)

        var errorDescription: String? {
            switch self {
            case .notConnected: return String(localized: "The tunnel is not connected.")
            case .timedOut: return String(localized: "The tunnel did not respond in time.")
            case .invalidResponse: return String(localized: "The tunnel returned an unexpected response.")
            case .provider(let message): return message
            }
        }
    }

    var connectedDate: Date? { manager?.connection.connectedDate }

    func sendMessage(_ message: [String: Any], timeout: TimeInterval = 10) async throws -> [String: Any] {
        guard status == .connected,
              let session = manager?.connection as? NETunnelProviderSession else {
            throw MessageError.notConnected
        }
        let payload = try JSONSerialization.data(withJSONObject: message)
        let reply: Data? = try await withCheckedThrowingContinuation { continuation in
            let gate = ResumeGate()
            do {
                try session.sendProviderMessage(payload) { @Sendable response in
                    if gate.claim() { continuation.resume(returning: response) }
                }
            } catch {
                if gate.claim() { continuation.resume(throwing: error) }
                return
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { @Sendable in
                if gate.claim() { continuation.resume(throwing: MessageError.timedOut) }
            }
        }
        guard let reply,
              let json = try? JSONSerialization.jsonObject(with: reply) as? [String: Any] else {
            throw MessageError.invalidResponse
        }
        return json
    }

    func control(_ method: String, params: String? = nil, timeout: TimeInterval = 10) async throws -> Data {
        var message: [String: Any] = ["type": "control", "method": method]
        if let params { message["params"] = params }
        let reply = try await sendMessage(message, timeout: timeout)
        guard reply["ok"] as? Bool == true, let result = reply["result"] as? String else {
            throw MessageError.provider(reply["error"] as? String ?? String(localized: "Unknown"))
        }
        return Data(result.utf8)
    }

    private func ensureManager(coreType: CoreType, configID: UUID) async throws -> NETunnelProviderManager {
        let m = manager ?? NETunnelProviderManager()
        TunnelProfile.apply(coreType: coreType, configID: configID, to: m)

        try await m.saveToPreferences()
        try await m.loadFromPreferences()
        manager = m
        isInstalled = true
        return m
    }
    
    private func disableTunnel() async throws {
        guard let m = manager else { return }
        if m.isOnDemandEnabled {
            m.isOnDemandEnabled = false
            try await m.saveToPreferences()
        }
        m.connection.stopVPNTunnel()
    }

    private func setupStatusObserver() {
        statusObserver = NotificationCenter.default
            .publisher(for: .NEVPNStatusDidChange)
            .compactMap { $0.object as? NEVPNConnection }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] connection in
                guard let self else { return }
                guard connection === self.manager?.connection else { return }
                let previous = self.status
                self.status = connection.status
                self.scheduleTransitionTimeout(for: connection.status)
                self.trackConnectFailures(previous: previous, current: connection.status)
                if !connection.status.isTransitioning { TunnelWidgets.reload() }
                if connection.status == .connected {
                    self.didConnect = true
                    self.queryCoreStatus()
                } else {
                    self.coreRunning = false
                    if (connection.status == .disconnected || connection.status == .invalid)
                        && self.pendingReconnect {
                        self.pendingReconnect = false
                        if let active = ConfigurationStore.shared.active {
                            Task { await self.setEnabled(true, configuration: active) }
                        }
                    }
                }
            }
    }
    
    private func trackConnectFailures(previous: NEVPNStatus, current: NEVPNStatus) {
        guard !didConnect,
              let m = manager, m.isOnDemandEnabled,
              previous == .connecting,
              current == .disconnected || current == .disconnecting else { return }
        Task { try? await self.disableTunnel() }
        if lastError == nil {
            lastError = "Connection failed. On-demand was disabled — re-enable the tunnel to retry."
        }
    }

    private func scheduleTransitionTimeout(for status: NEVPNStatus) {
        transitionTimeoutTask?.cancel()
        transitionTimeoutTask = nil
        guard status.isTransitioning else { return }
        transitionTimeoutTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: Self.transitionTimeoutNanos)
            guard !Task.isCancelled, let self else { return }
            await MainActor.run {
                guard self.status.isTransitioning else { return }
                Task { await self.forceReset() }
            }
        }
    }
    
    private func forceReset() async {
        pendingReconnect = false
        do {
            try await disableTunnel()
            if lastError == nil {
                lastError = "Tunnel reset after timing out. Check the configuration and try again."
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
    
    private func queryCoreStatus() {
        guard let session = manager?.connection as? NETunnelProviderSession else { return }
        let message: [String: Any] = ["type": "core-status"]
        guard let data = try? JSONSerialization.data(withJSONObject: message) else { return }
        try? session.sendProviderMessage(data) { [weak self] response in
            guard let self,
                  let response,
                  let json = try? JSONSerialization.jsonObject(with: response) as? [String: Any]
            else { return }
            let running = json["running"] as? Bool ?? true
            let error = json["error"] as? String
            DispatchQueue.main.async {
                guard self.status == .connected else { return }
                if running {
                    self.coreRunning = true
                } else {
                    self.coreRunning = false
                    self.lastError = error ?? "Core failed to start."
                    Task { try? await self.disableTunnel() }
                }
            }
        }
    }
}

nonisolated private final class ResumeGate: @unchecked Sendable {
    private let lock = NSLock()
    private var claimed = false

    func claim() -> Bool {
        lock.lock(); defer { lock.unlock() }
        if claimed { return false }
        claimed = true
        return true
    }
}
