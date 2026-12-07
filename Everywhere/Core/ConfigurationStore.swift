//
//  ConfigurationStore.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import AppIntents
import CoreData
import Foundation
import Observation

@Observable
final class ConfigurationStore {
    static let shared = ConfigurationStore()

    private(set) var configurations: [Configuration] = []

    var selectedCore: CoreType {
        didSet {
            EVCore.setSelectedCore(selectedCore)
            TunnelWidgets.reload()
        }
    }

    private(set) var activeIDByCoreType: [CoreType: UUID] = [:]

    var active: Configuration? {
        guard let id = activeIDByCoreType[selectedCore] else { return nil }
        return configurations.first { $0.id == id }
    }

    var configurationsForSelectedCore: [Configuration] {
        configurations.filter { $0.coreType == selectedCore }
    }

    private let context: NSManagedObjectContext

    private init() {
        self.context = PersistenceController.shared.container.viewContext

        self.selectedCore = EVCore.getSelectedCore()

        loadActiveMap()
        reload()
        seedIfEmpty()
    }

    func reload() {
        let request = NSFetchRequest<Configuration>(entityName: "Configuration")
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \Configuration.createdAt, ascending: true)
        ]
        configurations = (try? context.fetch(request)) ?? []
        var changed = false
        for (core, id) in activeIDByCoreType {
            if !configurations.contains(where: { $0.id == id }) {
                activeIDByCoreType[core] = nil
                changed = true
            }
        }
        if changed { persistActiveMap() }
        publishEntities()
    }

    @discardableResult
    func create(name: String, type: CoreType, content: String, sourceURL: String? = nil) -> Configuration {
        let cfg = Configuration(context: context)
        cfg.id = UUID()
        cfg.name = name
        cfg.type = type.rawValue
        cfg.content = content
        cfg.sourceURL = sourceURL
        cfg.createdAt = Date()
        cfg.updatedAt = Date()
        save()
        reload()
        if activeIDByCoreType[type] == nil {
            activeIDByCoreType[type] = cfg.id
            persistActiveMap()
        }
        return cfg
    }

    func update(_ cfg: Configuration, name: String? = nil, type: CoreType? = nil, content: String? = nil) {
        let oldType = cfg.coreType
        let renamed = name != nil && name != cfg.name
        if let name { cfg.name = name }
        if let newType = type, newType != oldType {
            cfg.coreType = newType
            if activeIDByCoreType[oldType] == cfg.id {
                activeIDByCoreType[oldType] = configurations.first {
                    $0.coreType == oldType && $0.id != cfg.id
                }?.id
            }
            if activeIDByCoreType[newType] == nil {
                activeIDByCoreType[newType] = cfg.id
            }
            persistActiveMap()
        }
        if let content { cfg.content = content }
        cfg.updatedAt = Date()
        save()
        withMutation(keyPath: \.configurations) {}
        if renamed || cfg.coreType != oldType { publishEntities() }
    }

    func delete(_ cfg: Configuration) {
        let type = cfg.coreType
        let id = cfg.id
        let wasActive = (activeIDByCoreType[type] == id)
        context.delete(cfg)
        save()
        EVCore.removeXraySelections(configID: id)
        reload()
        if wasActive {
            activeIDByCoreType[type] = configurations.first { $0.coreType == type }?.id
            persistActiveMap()
        }
    }

    func setActive(_ cfg: Configuration) {
        activeIDByCoreType[cfg.coreType] = cfg.id
        persistActiveMap()
    }

    func configuration(id: UUID) -> Configuration? {
        configurations.first { $0.id == id }
    }

    func isActive(_ cfg: Configuration) -> Bool {
        activeIDByCoreType[cfg.coreType] == cfg.id
    }

    private func publishEntities() {
        EverywhereShortcuts.updateAppShortcutParameters()
        ConfigurationIndexer.sync(configurations, activeIDs: Set(activeIDByCoreType.values))
        TunnelWidgets.reload()
    }

    // MARK: - Subscriptions

    nonisolated enum SubscriptionError: LocalizedError {
        case notSubscribed
        case http(Int)
        case invalidEncoding

        var errorDescription: String? {
            switch self {
            case .notSubscribed: return String(localized: "This configuration has no subscription URL.")
            case .http(let code): return String(localized: "Server returned HTTP \(code).")
            case .invalidEncoding: return String(localized: "Response is not valid UTF-8 text.")
            }
        }
    }

    nonisolated static func fetchConfig(
        from url: URL,
        core: CoreType,
        timeout: TimeInterval = 60
    ) async throws -> String {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.setValue(subscriptionUserAgent(for: core), forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw SubscriptionError.http(http.statusCode)
        }
        guard let content = String(data: data, encoding: .utf8) else {
            throw SubscriptionError.invalidEncoding
        }
        return content
    }

    nonisolated private static func subscriptionUserAgent(for core: CoreType) -> String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let app = "Everywhere/\(version ?? "1.0")"
        switch core {
        case .mihomo: return "clash.meta/1.19.34 mihomo/1.19.34 \(app)"
        case .singbox: return "SFI/1.14.7 (sing-box 1.14.7; \(app))"
        case .xray: return app
        }
    }

    func refreshSubscription(_ cfg: Configuration, timeout: TimeInterval = 60) async throws {
        guard let raw = cfg.sourceURL, let url = URL(string: raw) else {
            throw SubscriptionError.notSubscribed
        }
        let content = try await Self.fetchConfig(from: url, core: cfg.coreType, timeout: timeout)
        update(cfg, content: content)
    }

    // MARK: - Persistence helpers

    private func save() {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            NSLog("ConfigurationStore: save failed: \(error)")
        }
    }

    private func persistActiveMap() {
        let dict = activeIDByCoreType.reduce(into: [String: String]()) { acc, kv in
            acc[kv.key.rawValue] = kv.value.uuidString
        }
        EVCore.setActiveByCoreType(dict)
        TunnelWidgets.reload()
    }

    private func loadActiveMap() {
        let raw = EVCore.getActiveByCoreType()
        activeIDByCoreType = raw.reduce(into: [CoreType: UUID]()) { acc, kv in
            if let core = CoreType(rawValue: kv.key), let id = UUID(uuidString: kv.value) {
                acc[core] = id
            }
        }
    }

    // MARK: - First-run seeding

    private func seedIfEmpty() {
        guard configurations.isEmpty else { return }
        create(name: "Xray", type: .xray, content: ExampleConfigs.xray)
        create(name: "sing-box", type: .singbox, content: ExampleConfigs.singbox)
        create(name: "mihomo", type: .mihomo, content: ExampleConfigs.mihomo)
    }
}
