//
//  AdminEmpleadosView.swift
//  CineClub
//

import SwiftUI

struct AdminEmpleadosView: View {
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        AdminSectionPlaceholderView(
            kicker: "EQUIPO DE MOSTRADOR",
            title: "Empleados",
            icon: "person.badge.shield.checkmark",
            subtitle: "Próximamente: gestión de cuentas del personal y permisos de mostrador.",
            userName: userName,
            onOpenDrawer: onOpenDrawer,
            onTapProfile: onTapProfile
        )
    }
}
