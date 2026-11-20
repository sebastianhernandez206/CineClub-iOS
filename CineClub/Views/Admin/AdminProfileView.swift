//
//  AdminProfileView.swift
//  CineClub
//

import SwiftUI

struct AdminProfileView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @AppStorage("userId") private var userId: Int = 0
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("userEmail") private var userEmail: String = ""

    let roleDisplayTitle: String
    let onOpenDrawer: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 14) {
                        Button(action: onOpenDrawer) {
                            Image(systemName: "line.3.horizontal")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 32, height: 36)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("CUENTA ADMINISTRATIVA")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.6)
                                .foregroundStyle(Theme.textMuted)

                            Text("Mi Perfil")
                                .font(.system(size: 28, weight: .heavy))
                                .foregroundStyle(Theme.textPrimary)
                        }

                        Spacer()
                    }
                    .padding(.top, 8)

                    HStack(spacing: 16) {
                        AvatarBadgeView(fullName: userName, size: 68)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(userName.isEmpty ? "Empleado CineClub" : userName)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)

                            Text(roleDisplayTitle)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.textMuted)
                        }

                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        infoRow(label: "Correo", value: userEmail.isEmpty ? "—" : userEmail, isMono: false)
                        Divider().overlay(Theme.surfaceBorder)
                        infoRow(label: "Rol", value: roleDisplayTitle, isMono: false)
                        Divider().overlay(Theme.surfaceBorder)
                        infoRow(label: "ID de empleado", value: "#\(userId)", isMono: true)
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(hex: "#19191B"))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(Theme.surfaceBorder, lineWidth: 1)
                            )
                    )

                    Button {
                        authViewModel.logout()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Cerrar sesión")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(Color(hex: "#FF5A5F"))
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color(hex: "#1C1112"))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Theme.accentRed.opacity(0.35), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
    }

    private func infoRow(label: String, value: String, isMono: Bool) -> some View {
        HStack {
            Text(label)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(isMono ? Theme.Typography.monoBody : Theme.Typography.headline)
                .foregroundStyle(Theme.textPrimary)
        }
    }
}
