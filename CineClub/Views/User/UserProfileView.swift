//
//  UserProfileView.swift
//  CineClub
//

import SwiftUI

struct UserProfileView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @AppStorage("userId") private var userId: Int = 0
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("userEmail") private var userEmail: String = ""

    let onOpenDrawer: () -> Void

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

                    AvatarBadgeView(fullName: userName, size: 44)
                }
                .padding(.top, 8)

                VStack(spacing: 16) {
                    AvatarBadgeView(fullName: userName, size: 76)

                    VStack(spacing: 4) {
                        Text(userName.isEmpty ? "Miembro CineClub" : userName)
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.textPrimary)

                        Text(userEmail)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textSecondary)

                        HStack(spacing: 8) {
                            StatusBadgeView(text: "Miembro CineClub", variant: .available)
                            Text("ID #\(userId)")
                                .font(Theme.Typography.monoCaption)
                                .foregroundStyle(Theme.textMuted)
                        }
                        .padding(.top, 6)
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
            .padding(.horizontal, 18)
        }
    }
}

#Preview {
    UserProfileView(onOpenDrawer: {})
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
