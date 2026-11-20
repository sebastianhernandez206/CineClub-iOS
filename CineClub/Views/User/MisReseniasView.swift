//
//  MisReseniasView.swift
//  CineClub
//

import SwiftUI

struct MisReseniasView: View {
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack(spacing: 12) {
                    Button(action: onOpenDrawer) {
                        HStack(spacing: 10) {
                            Image(systemName: "line.3.horizontal")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)

                            CineClubLogoView(size: .compact)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: onTapProfile) {
                        AvatarBadgeView(fullName: userName, size: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                Spacer()

                VStack(spacing: 12) {
                    Image(systemName: "star")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(Color(hex: "#F5C518"))

                    Text("Mis Reseñas")
                        .font(Theme.Typography.display)
                        .foregroundStyle(Theme.textPrimary)

                    Text("Aquí aparecerán todas las calificaciones y comentarios que publiques sobre las películas del catálogo.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }

                Spacer()
            }
            .padding(.horizontal, 18)
        }
    }
}

#Preview {
    MisReseniasView(userName: "Laura Mendoza", onOpenDrawer: {}, onTapProfile: {})
        .preferredColorScheme(.dark)
}
