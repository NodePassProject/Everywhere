//
//  TunnelWidgets.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import WidgetKit

nonisolated enum TunnelWidgets {
    static let statusWidgetKind = "com.argsment.Everywhere.TunnelStatus"
    static let toggleControlKind = "com.argsment.Everywhere.TunnelToggle"

    static func reload() {
        WidgetCenter.shared.reloadTimelines(ofKind: statusWidgetKind)
        reloadControls()
    }

    static func reloadControls() {
        if #available(iOS 18.0, *) {
            ControlCenter.shared.reloadControls(ofKind: toggleControlKind)
        }
    }
}
