//
//  TunnelStatusCard.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents
import SwiftUI

struct TunnelStatusCard: View {
    let status: TunnelStatus
    let configurationName: String?
    let core: CoreType
    let connectedDate: Date?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: status == .connected ? "bolt.horizontal.circle.fill" : "bolt.horizontal.circle")
                .font(.largeTitle)
                .foregroundStyle(status == .connected ? Color.accentColor : Color.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(configurationName ?? core.displayName)
                    .font(.headline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let configurationName, configurationName != core.displayName {
                    Text(core.displayName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if status == .connected, let connectedDate {
                Text(connectedDate, style: .timer)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
