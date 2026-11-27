//
//  CoreControl.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Foundation
import NetworkExtension

enum CoreControl {
    static func backend(for feature: DashboardFeature) async throws -> DashboardBackend {
        let tunnel = TunnelManager.shared
        let store = ConfigurationStore.shared
        await tunnel.ensureLoaded()
        guard tunnel.status == .connected else { throw EverywhereIntentError.tunnelNotConnected }

        let running = tunnel.runningConfigurationID.flatMap(store.configuration(id:)) ?? store.active
        let core = running?.coreType ?? store.selectedCore
        guard feature.isAvailable(on: core) else { throw EverywhereIntentError.unavailable(on: core) }
        guard core == .xray || AppState.shared.dashboardEnabled else {
            throw EverywhereIntentError.dashboardDisabled
        }
        return DashboardBackendFactory.make(for: core, configID: running?.id)
    }

    static func selectableGroups() async throws -> [ProxyGroup] {
        let backend = try await backend(for: .selectNode)
        return try await backend.proxies().groups.filter { $0.isSelectable && !$0.isHidden }
    }

    static func setOutboundMode(_ mode: OutboundMode) async throws {
        let backend = try await backend(for: .outboundMode)
        let offered = try await backend.outboundMode().all
        guard let match = offered.first(where: { $0.caseInsensitiveCompare(mode.rawValue) == .orderedSame }) else {
            throw EverywhereIntentError.outboundModeUnavailable
        }
        try await backend.setOutboundMode(match)
    }

    static func selectableGroup(named name: String) async throws -> ProxyGroup {
        let backend = try await backend(for: .selectNode)
        let groups = try await backend.proxies().groups
        guard let found = match(name, in: groups.map(\.name)),
              let group = groups.first(where: { $0.name == found }) else {
            throw EverywhereIntentError.proxyGroupNotFound(name)
        }
        guard group.isSelectable else { throw EverywhereIntentError.proxyGroupNotSelectable(group.name) }
        return group
    }

    @discardableResult
    static func select(_ proxy: String, in group: ProxyGroup) async throws -> String {
        guard let member = match(proxy, in: group.members) else {
            throw EverywhereIntentError.proxyNotFound(proxy, group: group.name)
        }
        let backend = try await backend(for: .selectNode)
        try await backend.select(member, in: group.name)
        await closeConnections(through: group.name, backend: backend)
        return member
    }

    private static func match(_ name: String, in candidates: [String]) -> String? {
        candidates.first { $0 == name }
            ?? candidates.first { $0.caseInsensitiveCompare(name) == .orderedSame }
    }

    private static func closeConnections(through group: String, backend: DashboardBackend) async {
        guard DashboardPreferences.closeOnSwitch,
              DashboardFeature.connections.isAvailable(on: backend.core) else { return }
        do {
            for try await snapshot in backend.connections() {
                for connection in snapshot.connections where connection.chain.contains(group) {
                    try? await backend.closeConnection(connection.id)
                }
                break
            }
        } catch {}
    }
}
