//
//  AdminTabView.swift
//  CineClub
//

import SwiftUI

struct AdminTabView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("userEmail") private var userEmail: String = ""
    @AppStorage("userId") private var userId: Int = 0

    var body: some View {
        TabView {
            placeholderScreen(
                title: "Mostrador",
                subtitle: "Próximamente: registro de rentas físicas y entregas en mostrador."
            )
            .tabItem {
                Label("Mostrador", systemImage: "barcode.viewfinder")
            }

            placeholderScreen(
                title: "Inventario",
                subtitle: "Próximamente: administración de películas y copias físicas."
            )
            .tabItem {
                Label("Inventario", systemImage: "film.stack")
            }

            placeholderScreen(
                title: "Rentas",
                subtitle: "Próximamente: devoluciones, vencimientos y multas."
            )
            .tabItem {
                Label("Rentas", systemImage: "list.clipboard")
            }

            staffProfilePlaceholder
                .tabItem {
                    Label("Empleado", systemImage: "person.badge.shield.checkmark")
                }
        }
        .tint(Theme.accentRed)
    }

    private func placeholderScreen(title: String, subtitle: String) -> some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                headerBar

                Spacer()

                VStack(spacing: 12) {
                    StatusBadgeView(text: "Panel Empleado", variant: .available)

                    Text(title)
                        .font(Theme.Typography.display)
                        .foregroundStyle(Theme.textPrimary)

                    Text(subtitle)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }

    private var staffProfilePlaceholder: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                headerBar

                VStack(spacing: 16) {
                    AvatarBadgeView(fullName: userName, size: 72)

                    VStack(spacing: 4) {
                        Text(userName.isEmpty ? "Empleado CineClub" : userName)
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.textPrimary)

                        Text(userEmail)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textSecondary)

                        Text("EMPLEADO · ID #\(userId)")
                            .font(Theme.Typography.monoCaption)
                            .foregroundStyle(Theme.textMuted)
                            .padding(.top, 2)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                        .fill(Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )

                Button {
                    authViewModel.logout()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Cerrar Sesión")
                    }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())

                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }

    private var headerBar: some View {
        HStack {
            CineClubLogoView(size: .compact)
            Spacer()
            AvatarBadgeView(fullName: userName, size: 42)
        }
        .padding(.top, 8)
    }
}

#Preview {
    AdminTabView()
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
