//
//  TunnelSwitch.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import Foundation

enum TunnelSwitch {
    static func set(_ on: Bool) async throws {
        try await IntentActions.run {
            if on {
                try await IntentActions.connect(to: nil)
            } else {
                try await IntentActions.disconnect()
            }
        }
    }
}
