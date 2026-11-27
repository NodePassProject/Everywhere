//
//  TunnelSnapshot.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import CoreData
import Foundation
import NetworkExtension

struct TunnelSnapshot {
    var isInstalled: Bool
    var status: NEVPNStatus
    var core: CoreType
    var configurationName: String?

    var isOn: Bool { status.isOnOrTurningOn }

    static let placeholder = TunnelSnapshot(
        isInstalled: true, status: .disconnected, core: .xray, configurationName: nil
    )

    static func current() async -> TunnelSnapshot {
        let manager = try? await TunnelProfile.loadInstalled()
        let status = manager?.connection.status ?? .invalid
        let active = TunnelProfile.activeConfigurationID()

        var core = active?.core ?? EVCore.getSelectedCore()
        var id = active?.id
        if status.isActive, let manager, let running = TunnelProfile.configurationID(of: manager) {
            id = running
            let proto = manager.protocolConfiguration as? NETunnelProviderProtocol
            if let raw = proto?.providerConfiguration?["coreType"] as? String,
               let runningCore = CoreType(rawValue: raw) {
                core = runningCore
            }
        }

        var name: String?
        if let id { name = await configurationName(for: id) }
        return TunnelSnapshot(
            isInstalled: manager != nil, status: status, core: core, configurationName: name
        )
    }

    private static func configurationName(for id: UUID) async -> String? {
        guard FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: EVCore.Identifier.appGroupSuite
        ) != nil else { return nil }
        let context = PersistenceController.shared.container.newBackgroundContext()
        return await context.perform {
            let request = NSFetchRequest<Configuration>(entityName: "Configuration")
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            request.fetchLimit = 1
            return (try? context.fetch(request))?.first?.name
        }
    }
}
