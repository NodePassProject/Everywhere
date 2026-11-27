//
//  TunnelStatusWidget.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import AppIntents
import NetworkExtension
import SwiftUI
import WidgetKit

struct TunnelStatusEntry: TimelineEntry {
    let date: Date
    let snapshot: TunnelSnapshot
}

struct TunnelStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> TunnelStatusEntry {
        TunnelStatusEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (TunnelStatusEntry) -> Void) {
        guard !context.isPreview else {
            completion(TunnelStatusEntry(date: .now, snapshot: .placeholder))
            return
        }
        Task {
            completion(TunnelStatusEntry(date: .now, snapshot: await .current()))
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<TunnelStatusEntry>) -> Void) {
        Task {
            let entry = TunnelStatusEntry(date: .now, snapshot: await .current())
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
        }
    }
}

struct TunnelStatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: TunnelWidgets.statusWidgetKind, provider: TunnelStatusProvider()) { entry in
            TunnelStatusWidgetView(snapshot: entry.snapshot)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Tunnel")
        .description("Shows the tunnel status and turns it on or off.")
        .supportedFamilies([.systemSmall])
    }
}

struct TunnelStatusWidgetView: View {
    let snapshot: TunnelSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: snapshot.isOn ? "bolt.horizontal.circle.fill" : "bolt.horizontal.circle")
                .font(.title)
                .foregroundStyle(snapshot.isOn ? Color.accentColor : Color.secondary)
            Spacer(minLength: 4)
            Text(statusText)
                .font(.headline)
            Text(snapshot.configurationName ?? snapshot.core.displayName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 6)
            if snapshot.isInstalled {
                toggleButton
            } else {
                Text("Open Everywhere to set up the tunnel.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var toggleButton: some View {
        if snapshot.isOn {
            Button(intent: SetTunnelEnabledIntent(value: false)) {
                Text("Disconnect").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        } else {
            Button(intent: SetTunnelEnabledIntent(value: true)) {
                Text("Connect").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var statusText: LocalizedStringKey {
        switch snapshot.status {
        case .connected: return "Connected"
        case .connecting: return "Connecting"
        case .disconnecting: return "Disconnecting"
        case .reasserting: return "Reconnecting"
        case .disconnected: return "Disconnected"
        case .invalid: return "Not Configured"
        @unknown default: return "Disconnected"
        }
    }
}

#Preview(as: .systemSmall) {
    TunnelStatusWidget()
} timeline: {
    TunnelStatusEntry(date: .now, snapshot: .placeholder)
    TunnelStatusEntry(
        date: .now,
        snapshot: TunnelSnapshot(isInstalled: true, status: .connected, core: .singbox, configurationName: "Home")
    )
}
