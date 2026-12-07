//
//  TunnelManager.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import Foundation
import NetworkExtension
import Observation

@Observable
final class TunnelManager {
    static let shared = TunnelManager()

    private(set) var status: NEVPNStatus = .disconnected
    private(set) var isReady: Bool = false
    private(set) var coreRunning: Bool = false
    private(set) var lastError: String?
    private(set) var pendingReconnect: Bool = false
    private(set) var isInstalled: Bool = false
    private var manager: NETunnelProviderManager?
    @ObservationIgnored private var statusTask: Task<Void, Never>?
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    @ObservationIgnored private var didConnect: Bool = false

    @ObservationIgnored private var transitionTimeoutTask: Task<Void, Never>?
    @ObservationIgnored private var reconnectTask: Task<Void, Never>?
    private static let transitionTimeout: Duration = .seconds(30)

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
            lastError = String(localized: "No configuration is active.")
            return
        }
        do {
            if on {
                // Cleared before starting: a failed start reports its reason later.
                lastError = nil
                try await start(configuration: configuration)
            } else {
                try await stop()
                lastError = nil
            }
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
            try await Task.sleep(for: .milliseconds(100))
        }
        throw ControlError.timedOut
    }

    func disconnectAndWait(timeout: TimeInterval = 15) async throws {
        await ensureLoaded()
        try await stop()
        let started = Date()
        while status.isActive {
            guard Date().timeIntervalSince(started) < timeout else { throw ControlError.timedOut }
            try await Task.sleep(for: .milliseconds(100))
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
            try? await Task.sleep(for: .milliseconds(800))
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

    // MARK: - Start failures

    /// Picks up a start that failed while the app was not watching (on-demand,
    /// the widget, Control Center).
    func checkStartFailure() async {
        await ensureLoaded()
        guard reportStartFailure() else { return }
        await pauseOnDemand()
    }

    private func reportStartFailure() -> Bool {
        guard let failure = EVCore.takeTunnelStartFailure() else { return false }
        lastError = switch failure.stage {
        case .configuration:
            String(localized: "The configuration could not be loaded: \(failure.detail)")
        case .networkSettings:
            String(localized: "The tunnel settings could not be applied: \(failure.detail)")
        case .interface:
            String(localized: "The tunnel interface is not available.")
        case .core:
            String(localized: "The core failed to start: \(failure.detail)")
        }
        return true
    }

    /// On-demand would keep retrying a start that fails the same way every time.
    private func pauseOnDemand() async {
        guard manager?.isOnDemandEnabled == true else { return }
        try? await disableTunnel()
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
        statusTask = Task { [weak self] in
            for await notification in NotificationCenter.default.notifications(named: .NEVPNStatusDidChange) {
                guard let connection = notification.object as? NEVPNConnection else { continue }
                self?.handleStatusChange(of: connection)
            }
        }
    }

    private func handleStatusChange(of connection: NEVPNConnection) {
        guard connection === manager?.connection else { return }
        let previous = status
        status = connection.status
        scheduleTransitionTimeout(for: connection.status)
        if !connection.status.isOnOrTurningOn, reportStartFailure() {
            Task { await pauseOnDemand() }
        } else {
            trackConnectFailures(previous: previous, current: connection.status)
        }
        if !connection.status.isTransitioning { TunnelWidgets.reload() }
        if connection.status == .connected {
            didConnect = true
            queryCoreStatus()
        } else {
            coreRunning = false
            if (connection.status == .disconnected || connection.status == .invalid)
                && pendingReconnect {
                pendingReconnect = false
                if let active = ConfigurationStore.shared.active {
                    Task { await setEnabled(true, configuration: active) }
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
            lastError = String(localized: "Connection failed. On-demand was disabled — re-enable the tunnel to retry.")
        }
    }

    private func scheduleTransitionTimeout(for status: NEVPNStatus) {
        transitionTimeoutTask?.cancel()
        transitionTimeoutTask = nil
        guard status.isTransitioning else { return }
        transitionTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: Self.transitionTimeout)
            guard !Task.isCancelled, let self, self.status.isTransitioning else { return }
            Task { await self.forceReset() }
        }
    }
    
    private func forceReset() async {
        pendingReconnect = false
        do {
            try await disableTunnel()
            if lastError == nil {
                lastError = String(localized: "Tunnel reset after timing out. Check the configuration and try again.")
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
            guard let self, response != nil else { return }
            Task { @MainActor in
                guard self.status == .connected else { return }
                self.coreRunning = true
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
