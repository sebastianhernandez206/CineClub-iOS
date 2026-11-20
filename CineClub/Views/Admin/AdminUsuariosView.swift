//
//  AdminUsuariosView.swift
//  CineClub
//

import SwiftUI

struct AdminUsuariosView: View {
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        AdminSectionPlaceholderView(
            kicker: "DIRECTORIO DE MIEMBROS",
            title: "Usuarios",
            icon: "person.2",
            subtitle: "Próximamente: consulta y administración de miembros registrados en CineClub.",
            userName: userName,
            onOpenDrawer: onOpenDrawer,
            onTapProfile: onTapProfile
        )
    }
}
