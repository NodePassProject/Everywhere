//
//  TunnelProfile.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Foundation
import NetworkExtension

nonisolated enum TunnelProfile {
    static func loadInstalled() async throws -> NETunnelProviderManager? {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        return managers.first {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?
                .providerBundleIdentifier == EVCore.Identifier.networkExtension
        } ?? managers.first
    }

    static func activeConfigurationID() -> (core: CoreType, id: UUID)? {
        let core = EVCore.getSelectedCore()
        guard let raw = EVCore.getActiveByCoreType()[core.rawValue],
              let id = UUID(uuidString: raw) else { return nil }
        return (core, id)
    }

    static func configurationID(of manager: NETunnelProviderManager) -> UUID? {
        guard let proto = manager.protocolConfiguration as? NETunnelProviderProtocol,
              let raw = proto.providerConfiguration?["configID"] as? String else { return nil }
        return UUID(uuidString: raw)
    }

    @discardableResult
    static func apply(coreType: CoreType, configID: UUID, to manager: NETunnelProviderManager) -> Bool {
        var changed = false
        func assign<Root: AnyObject, Value: Equatable>(
            _ root: Root, _ keyPath: ReferenceWritableKeyPath<Root, Value>, _ value: Value
        ) {
            guard root[keyPath: keyPath] != value else { return }
            root[keyPath: keyPath] = value
            changed = true
        }

        let existing = manager.protocolConfiguration as? NETunnelProviderProtocol
        let proto = existing ?? NETunnelProviderProtocol()
        if existing == nil { changed = true }

        assign(proto, \.providerBundleIdentifier, EVCore.Identifier.networkExtension)
        assign(proto, \.serverAddress, "Everywhere")
        let providerConfiguration = [
            "coreType": coreType.rawValue,
            "configID": configID.uuidString
        ]
        if proto.providerConfiguration as? [String: String] != providerConfiguration {
            proto.providerConfiguration = providerConfiguration
            changed = true
        }
        assign(proto, \.includeAllNetworks, EVCore.getTunnelIncludeAllNetworks())
        assign(proto, \.excludeLocalNetworks, !EVCore.getTunnelIncludeLocalNetworks())
        if #available(iOS 16.4, *) {
            assign(proto, \.excludeCellularServices, !EVCore.getTunnelIncludeCellularServices())
        }
        if #available(iOS 17.0, *) {
            assign(proto, \.excludeAPNs, !EVCore.getTunnelIncludeAPNs())
        }
        manager.protocolConfiguration = proto
        assign(manager, \.localizedDescription, EVCore.Identifier.tunnelDescription)
        assign(manager, \.isEnabled, true)

        if EVCore.getAlwaysOnEnabled() {
            if !manager.isOnDemandEnabled || (manager.onDemandRules ?? []).isEmpty {
                let rule = NEOnDemandRuleConnect()
                rule.interfaceTypeMatch = .any
                manager.onDemandRules = [rule]
                manager.isOnDemandEnabled = true
                changed = true
            }
        } else if manager.isOnDemandEnabled || !(manager.onDemandRules ?? []).isEmpty {
            manager.onDemandRules = nil
            manager.isOnDemandEnabled = false
            changed = true
        }
        return changed
    }
}

extension NEVPNStatus {
    nonisolated var isTransitioning: Bool {
        self == .connecting || self == .disconnecting || self == .reasserting
    }

    nonisolated var isActive: Bool {
        self == .connected || isTransitioning
    }

    nonisolated var isOnOrTurningOn: Bool {
        self == .connected || self == .connecting || self == .reasserting
    }
}
