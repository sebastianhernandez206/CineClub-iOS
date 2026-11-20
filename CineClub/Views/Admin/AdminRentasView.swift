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

// MARK: - Reusable Admin Placeholder Layout

struct AdminSectionPlaceholderView: View {
    let kicker: String
    let title: String
    let icon: String
    let subtitle: String
    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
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
                        Text(kicker)
                            .font(Theme.Typography.sectionKicker)
                            .tracking(1.6)
                            .foregroundStyle(Theme.textMuted)

                        Text(title)
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(Theme.textPrimary)
                    }

                    Spacer()

                    Button(action: onTapProfile) {
                        AvatarBadgeView(fullName: userName, size: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                Spacer()

                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(hex: "#2C1214"))
                            .frame(width: 66, height: 66)

                        Image(systemName: icon)
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(Theme.accentRed)
                    }

                    Text(title)
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.textPrimary)

                    Text(subtitle)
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
