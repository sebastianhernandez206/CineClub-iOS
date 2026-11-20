//
//  UserDrawerView.swift
//  CineClub
//

import SwiftUI

// MARK: - User Tabs

enum UserTab: String, CaseIterable, Identifiable {
    case catalogo
    case misRentas
    case misResenias
    case perfil

    var id: String { rawValue }

    var title: String {
        switch self {
        case .catalogo: return "Catálogo"
        case .misRentas: return "Mis Rentas"
        case .misResenias: return "Mis Reseñas"
        case .perfil: return "Perfil"
        }
    }

    var systemImage: String {
        switch self {
        case .catalogo: return "film"
        case .misRentas: return "clock.arrow.circlepath"
        case .misResenias: return "star"
        case .perfil: return "person"
        }
    }
}

// MARK: - Drawer View

struct UserDrawerView: View {
    @Binding var isOpen: Bool
    @Binding var selectedTab: UserTab

    let userName: String

    @GestureState private var dragOffset: CGFloat = 0

    private let drawerWidth: CGFloat = 300

    var body: some View {
        ZStack(alignment: .leading) {
            if isOpen {
                // Dimmed scrim over underlying screen & tab bar
                Color.black.opacity(0.64)
                    .ignoresSafeArea()
                    .onTapGesture {
                        closeDrawer()
                    }
                    .transition(.opacity)

                drawerPanel
                    .frame(width: drawerWidth)
                    .offset(x: min(0, dragOffset))
                    .transition(.move(edge: .leading))
                    .gesture(
                        DragGesture(minimumDistance: 12)
                            .updating($dragOffset) { value, state, _ in
                                if value.translation.width < 0 {
                                    state = value.translation.width
                                }
                            }
                            .onEnded { value in
                                if value.translation.width < -70 || value.predictedEndTranslation.width < -140 {
                                    closeDrawer()
                                }
                            }
                    )
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: isOpen)
    }

    private var drawerPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top Brand Header + Close Button
            HStack(spacing: 12) {
                CineClubLogoView(size: .compact)

                Spacer()

                Button {
                    closeDrawer()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Cerrar menú")
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 28)

            // Section Kicker
            Text("MI ESPACIO")
                .font(Theme.Typography.sectionKicker)
                .tracking(1.6)
                .foregroundStyle(Theme.textMuted)
                .padding(.horizontal, 22)
                .padding(.bottom, 12)

            // Navigation Items
            VStack(spacing: 6) {
                ForEach(UserTab.allCases) { tab in
                    drawerRow(for: tab)
                }
            }
            .padding(.horizontal, 14)

            Spacer()

            // Footer Divider & Member Info
            Rectangle()
                .fill(Theme.surfaceBorder)
                .frame(height: 1)
                .padding(.horizontal, 18)

            Button {
                selectedTab = .perfil
                closeDrawer()
            } label: {
                HStack(spacing: 14) {
                    AvatarBadgeView(fullName: userName, size: 46)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(userName.isEmpty ? "Miembro CineClub" : userName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)

                        Text("Miembro CineClub")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(Theme.textMuted)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .frame(maxHeight: .infinity)
        .background(
            Color(hex: "#151515")
                .ignoresSafeArea()
        )
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Theme.surfaceBorder)
                .frame(width: 1)
                .ignoresSafeArea()
        }
        .shadow(color: .black.opacity(0.45), radius: 22, x: 8, y: 0)
    }

    private func drawerRow(for tab: UserTab) -> some View {
        let isActive = selectedTab == tab

        return Button {
            selectedTab = tab
            closeDrawer()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: tab.systemImage)
                    .font(.system(size: 18, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? Theme.textPrimary : Theme.textMuted)
                    .frame(width: 24)

                Text(tab.title)
                    .font(.system(size: 16, weight: isActive ? .semibold : .medium))
                    .foregroundStyle(isActive ? Theme.textPrimary : Theme.textSecondary)

                Spacer()

                if isActive {
                    Circle()
                        .fill(Theme.accentRed)
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                    .fill(isActive ? Color(hex: "#291214") : .clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                            .stroke(isActive ? Theme.accentRed.opacity(0.18) : .clear, lineWidth: 1)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func closeDrawer() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
            isOpen = false
        }
    }
}

#Preview {
    ZStack {
        Theme.background.ignoresSafeArea()
        UserDrawerView(
            isOpen: .constant(true),
            selectedTab: .constant(.catalogo),
            userName: "Laura Mendoza"
        )
    }
    .preferredColorScheme(.dark)
}
