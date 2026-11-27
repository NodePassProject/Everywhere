//
//  ConfigurationEntity.swift
//  Everywhere
//
//  Created by NodePassProject on 11/25/26.
//

import AppIntents
import Foundation

struct ConfigurationEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Configuration"
    static let defaultQuery = ConfigurationQuery()

    let id: UUID

    @Property(title: "Name")
    var name: String

    @Property(title: "Core")
    var core: CoreType

    @Property(title: "Active")
    var isActive: Bool

    @Property(title: "Subscribed")
    var isSubscribed: Bool

    @Property(title: "Last Updated")
    var updatedAt: Date

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(core.displayName)",
            image: .init(named: core.rawValue)
        )
    }

    @MainActor
    init(_ configuration: Configuration) {
        self.init(configuration, isActive: ConfigurationStore.shared.isActive(configuration))
    }

    @MainActor
    init(_ configuration: Configuration, isActive: Bool) {
        self.id = configuration.id
        self.name = configuration.name
        self.core = configuration.coreType
        self.isActive = isActive
        self.isSubscribed = configuration.sourceURL != nil
        self.updatedAt = configuration.updatedAt
    }
}

struct ConfigurationQuery: EnumerableEntityQuery, EntityStringQuery {
    @available(iOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [ConfigurationEntity] {
        let store = ConfigurationStore.shared
        return identifiers.compactMap { store.configuration(id: $0) }.map(ConfigurationEntity.init)
    }

    @MainActor
    func allEntities() async throws -> [ConfigurationEntity] {
        ConfigurationStore.shared.configurations.map(ConfigurationEntity.init)
    }

    @MainActor
    func entities(matching string: String) async throws -> [ConfigurationEntity] {
        ConfigurationStore.shared.configurations
            .filter { $0.name.localizedCaseInsensitiveContains(string) }
            .map(ConfigurationEntity.init)
    }
}

struct SubscribedConfigurationOptions: DynamicOptionsProvider {
    @MainActor
    func results() async throws -> [ConfigurationEntity] {
        ConfigurationStore.shared.configurations
            .filter { $0.sourceURL != nil }
            .map(ConfigurationEntity.init)
    }
}
