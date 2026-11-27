//
//  TunnelToggleControl.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents
import NetworkExtension
import SwiftUI
import WidgetKit

@available(iOS 18.0, *)
struct TunnelToggleControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: TunnelWidgets.toggleControlKind, provider: Provider()) { isOn in
            ControlWidgetToggle("Everywhere", isOn: isOn, action: SetTunnelEnabledIntent()) { isOn in
                Label(
                    isOn ? "On" : "Off",
                    systemImage: isOn ? "bolt.horizontal.circle.fill" : "bolt.horizontal.circle"
                )
            }
        }
        .displayName("Tunnel")
        .description("Turns the Everywhere tunnel on or off.")
    }

    struct Provider: ControlValueProvider {
        var previewValue: Bool { false }

        func currentValue() async -> Bool {
            let manager = try? await TunnelProfile.loadInstalled()
            return manager?.connection.status.isOnOrTurningOn ?? false
        }
    }
}
