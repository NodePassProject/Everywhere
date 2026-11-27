//
//  EverywhereWidgetBundle.swift
//  Everywhere
//
//  Created by NodePassProject on 11/26/26.
//

import SwiftUI
import WidgetKit

@main
struct EverywhereWidgetBundle: WidgetBundle {
    var body: some Widget {
        TunnelStatusWidget()
        if #available(iOS 18.0, *) {
            TunnelToggleControl()
        }
    }
}
