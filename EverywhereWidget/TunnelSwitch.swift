//
//  TunnelSwitch.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Foundation
import NetworkExtension

enum TunnelSwitchError: Error, CustomLocalizedStringResourceConvertible {
    case notInstalled
    case noActiveConfiguration
    case failed

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notInstalled:
            return "Open Everywhere and turn on the tunnel once to install the VPN configuration."
        case .noActiveConfiguration:
            return "No configuration is active."
        case .failed:
            return "The tunnel failed to connect."
        }
    }
}

@MainActor
enum TunnelSwitch {
    private static let pollInterval: Duration = .milliseconds(200)

    static func set(_ on: Bool) async throws {
        guard let manager = try await TunnelProfile.loadInstalled() else {
            throw TunnelSwitchError.notInstalled
        }
        if on {
            try await turnOn(manager)
        } else {
            try await turnOff(manager)
        }
    }

    private static func turnOn(_ manager: NETunnelProviderManager) async throws {
        guard !manager.connection.status.isOnOrTurningOn else { return }
        guard let active = TunnelProfile.activeConfigurationID() else {
            throw TunnelSwitchError.noActiveConfiguration
        }
        try await wait(upTo: 5) { !manager.connection.status.isActive }

        if TunnelProfile.apply(coreType: active.core, configID: active.id, to: manager) {
            try await manager.saveToPreferences()
            try await manager.loadFromPreferences()
        }
        try manager.connection.startVPNTunnel()

        var sawActive = false
        let started = Date()
        while Date().timeIntervalSince(started) < 10 {
            let status = manager.connection.status
            if status == .connected { return }
            if status.isActive {
                sawActive = true
            } else if sawActive || Date().timeIntervalSince(started) > 3 {
                throw TunnelSwitchError.failed
            }
            try await Task.sleep(for: pollInterval)
        }
    }

    private static func turnOff(_ manager: NETunnelProviderManager) async throws {
        if manager.isOnDemandEnabled {
            manager.isOnDemandEnabled = false
            try await manager.saveToPreferences()
        }
        manager.connection.stopVPNTunnel()
        try await wait(upTo: 10) { !manager.connection.status.isActive }
    }

    private static func wait(upTo seconds: TimeInterval, until done: () -> Bool) async throws {
        let started = Date()
        while !done(), Date().timeIntervalSince(started) < seconds {
            try await Task.sleep(for: pollInterval)
        }
    }
}
