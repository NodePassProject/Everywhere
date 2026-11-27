//
//  IntentActions.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import Foundation
import NetworkExtension

enum IntentActions {
    static func run<T>(_ body: () async throws -> T) async throws -> T {
        do {
            return try await body()
        } catch let error as EverywhereIntentError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw EverywhereIntentError.underlying(error.localizedDescription)
        }
    }

    static func resolve(_ entity: ConfigurationEntity) throws -> Configuration {
        guard let configuration = ConfigurationStore.shared.configuration(id: entity.id) else {
            throw EverywhereIntentError.configurationNotFound
        }
        return configuration
    }

    @discardableResult
    static func connect(using entity: ConfigurationEntity?) async throws -> Configuration {
        try await connect(to: entity.map(resolve))
    }

    @discardableResult
    static func connect(to configuration: Configuration?) async throws -> Configuration {
        let tunnel = TunnelManager.shared
        await tunnel.ensureLoaded()

        guard let target = configuration ?? ConfigurationStore.shared.active else {
            throw EverywhereIntentError.noActiveConfiguration
        }
        guard tunnel.isInstalled else { throw EverywhereIntentError.tunnelNotInstalled }

        if tunnel.status.isActive, tunnel.runningConfigurationID != target.id {
            try await tunnel.disconnectAndWait()
        }
        activate(target)
        try await tunnel.connectAndWait(configuration: target)
        return target
    }

    static func open(_ entity: ConfigurationEntity) throws {
        AppRouter.shared.open(try resolve(entity))
    }

    static func disconnect() async throws {
        try await TunnelManager.shared.disconnectAndWait()
    }

    @discardableResult
    static func switchConfiguration(to entity: ConfigurationEntity) async throws -> Configuration {
        let target = try resolve(entity)
        try await switchConfiguration(to: target)
        return target
    }

    static func switchConfiguration(to target: Configuration) async throws {
        let tunnel = TunnelManager.shared
        await tunnel.ensureLoaded()

        let reconnects = tunnel.status.isActive && tunnel.runningConfigurationID != target.id
        if reconnects { try await tunnel.disconnectAndWait() }
        activate(target)
        if reconnects { try await tunnel.connectAndWait(configuration: target) }
    }

    static func switchCore(to core: CoreType) async throws {
        let store = ConfigurationStore.shared
        let tunnel = TunnelManager.shared
        await tunnel.ensureLoaded()

        guard store.selectedCore != core else { return }
        guard tunnel.status.isActive else {
            store.selectedCore = core
            return
        }
        guard let id = store.activeIDByCoreType[core],
              let target = store.configuration(id: id) else {
            throw EverywhereIntentError.noConfiguration(for: core)
        }
        try await tunnel.disconnectAndWait()
        store.selectedCore = core
        try await tunnel.connectAndWait(configuration: target)
    }

    static func activate(_ configuration: Configuration) {
        let store = ConfigurationStore.shared
        if !store.isActive(configuration) { store.setActive(configuration) }
        if store.selectedCore != configuration.coreType { store.selectedCore = configuration.coreType }
    }
}
