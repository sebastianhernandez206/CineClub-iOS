//
//  AdminRentasView.swift
//  CineClub
//

import SwiftUI

struct AdminRentasView: View {
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        AdminSectionPlaceholderView(
            kicker: "MOSTRADOR Y SEGUIMIENTO",
            title: "Rentas",
            icon: "clock.arrow.circlepath",
            subtitle: "Próximamente: administración de rentas activas, vencidas, nuevas entregas y devoluciones.",
            userName: userName,
            onOpenDrawer: onOpenDrawer,
            onTapProfile: onTapProfile
        )
    }
}
