//
//  MainTabView.swift
//  CineClub
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("userEmail") private var userEmail: String = ""
    @AppStorage("userId") private var userId: Int = 0

    var body: some View {
        TabView {
            placeholderScreen(
                title: "Catálogo",
                subtitle: "Próximamente: exploración y renta de películas físicas."
            )
            .tabItem {
                Label("Catálogo", systemImage: "film")
            }

            placeholderScreen(
                title: "Mis Rentas",
                subtitle: "Próximamente: historial de rentas activas y folios."
            )
            .tabItem {
                Label("Mis Rentas", systemImage: "clock.arrow.circlepath")
            }

            placeholderScreen(
                title: "Mis Reseñas",
                subtitle: "Próximamente: tus calificaciones y reseñas."
            )
            .tabItem {
                Label("Mis Reseñas", systemImage: "star")
            }

            profilePlaceholder
                .tabItem {
                    Label("Perfil", systemImage: "person")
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
                    StatusBadgeView(text: "Sesión Activa · Usuario", variant: .available)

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

    private var profilePlaceholder: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                headerBar

                VStack(spacing: 16) {
                    AvatarBadgeView(fullName: userName, size: 72)

                    VStack(spacing: 4) {
                        Text(userName.isEmpty ? "Miembro CineClub" : userName)
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.textPrimary)

                        Text(userEmail)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textSecondary)

                        Text("ID #\(userId)")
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
    MainTabView()
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
