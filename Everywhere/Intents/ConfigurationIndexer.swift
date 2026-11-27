//
//  ConfigurationIndexer.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents
import CoreSpotlight

@available(iOS 18.0, *)
extension ConfigurationEntity: IndexedEntity {}

/// Keeps the Spotlight index in step with the stored configurations.
enum ConfigurationIndexer {
    private static var pending: Task<Void, Never>?

    static func sync(_ configurations: [Configuration], activeIDs: Set<UUID>) {
        guard #available(iOS 18.0, *) else { return }
        let entities = configurations.map {
            ConfigurationEntity($0, isActive: activeIDs.contains($0.id))
        }
        let previous = pending
        pending = Task {
            await previous?.value
            let index = CSSearchableIndex.default()
            do {
                try await index.deleteAppEntities(ofType: ConfigurationEntity.self)
                try await index.indexAppEntities(entities)
            } catch {
                NSLog("ConfigurationIndexer: indexing failed: \(error)")
            }
        }
    }
}
