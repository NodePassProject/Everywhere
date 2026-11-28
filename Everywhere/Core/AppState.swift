//
//  AppState.swift
//  Everywhere
//
//  Created by NodePassProject on 5/2/26.
//

import Foundation
import Observation

@Observable
final class AppState {
    static let shared = AppState()

    var alwaysOnEnabled: Bool {
        didSet { EVCore.setAlwaysOnEnabled(alwaysOnEnabled) }
    }

    var tunnelNetworkSettings: TunnelNetworkSettings {
        didSet { EVCore.setTunnelNetworkSettings(tunnelNetworkSettings) }
    }

    var tunnelIncludeAllNetworks: Bool {
        didSet { EVCore.setTunnelIncludeAllNetworks(tunnelIncludeAllNetworks) }
    }

    var tunnelIncludeLocalNetworks: Bool {
        didSet { EVCore.setTunnelIncludeLocalNetworks(tunnelIncludeLocalNetworks) }
    }

    var tunnelIncludeAPNs: Bool {
        didSet { EVCore.setTunnelIncludeAPNs(tunnelIncludeAPNs) }
    }

    var tunnelIncludeCellularServices: Bool {
        didSet { EVCore.setTunnelIncludeCellularServices(tunnelIncludeCellularServices) }
    }
    
    var dashboardEnabled: Bool {
        didSet { EVCore.setDashboardEnabled(dashboardEnabled) }
    }

    var dashboardHidden = false

    private init() {
        self.alwaysOnEnabled = EVCore.getAlwaysOnEnabled()
        self.tunnelNetworkSettings = EVCore.getTunnelNetworkSettings()
        self.tunnelIncludeAllNetworks = EVCore.getTunnelIncludeAllNetworks()
        self.tunnelIncludeLocalNetworks = EVCore.getTunnelIncludeLocalNetworks()
        self.tunnelIncludeAPNs = EVCore.getTunnelIncludeAPNs()
        self.tunnelIncludeCellularServices = EVCore.getTunnelIncludeCellularServices()
        self.dashboardEnabled = EVCore.getDashboardEnabled()
    }
}
