//
//  AdminTabView.swift
//  CineClub
//

import SwiftUI

struct AdminTabView: View {
    @AppStorage("userName") private var userName: String = ""
    @AppStorage("userRole") private var userRole: String = ""

    @StateObject private var dashboardViewModel = AdminDashboardViewModel()
    @StateObject private var adminPeliculasViewModel = AdminPeliculasViewModel()
    @StateObject private var adminRentasViewModel = AdminRentasViewModel()
    @StateObject private var adminUsuariosViewModel = AdminUsuariosViewModel()
    @StateObject private var adminEmpleadosViewModel = AdminEmpleadosViewModel()
    @StateObject private var adminReseniasViewModel = AdminReseniasViewModel()
    @StateObject private var adminProfileViewModel = AdminProfileViewModel()

    @State private var selectedSection: AdminSection = .dashboard
    @State private var isDrawerOpen: Bool = false

    private var roleDisplayTitle: String {
        let normalized = userRole.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if normalized == "ADMIN" || normalized == "ADMINISTRADOR" || normalized == "ADMINISTRADORA" {
            return "Administrador"
        }
        return "Empleado"
    }

    var body: some View {
        ZStack(alignment: .leading) {
            VStack(spacing: 0) {
                // Active Admin Section Content
                Group {
                    switch selectedSection {
                    case .dashboard:
                        AdminDashboardView(
                            viewModel: dashboardViewModel,
                            peliculasViewModel: adminPeliculasViewModel,
                            rentasViewModel: adminRentasViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onSelectSection: selectSection
                        )

                    case .peliculas:
                        AdminPeliculasView(
                            viewModel: adminPeliculasViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onTapProfile: { selectSection(.perfil) },
                            onCatalogChanged: {
                                Task { await dashboardViewModel.loadDashboard() }
                            }
                        )

                    case .rentas:
                        AdminRentasView(
                            viewModel: adminRentasViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onTapProfile: { selectSection(.perfil) },
                            onRentasChanged: {
                                Task {
                                    await dashboardViewModel.loadDashboard()
                                    await adminPeliculasViewModel.fetchPeliculas()
                                }
                            }
                        )

                    case .usuarios:
                        AdminUsuariosView(
                            viewModel: adminUsuariosViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onTapProfile: { selectSection(.perfil) },
                            onUsuariosChanged: {
                                Task { await dashboardViewModel.loadDashboard() }
                            }
                        )

                    case .empleados:
                        AdminEmpleadosView(
                            viewModel: adminEmpleadosViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onTapProfile: { selectSection(.perfil) }
                        )

                    case .resenias:
                        AdminReseniasView(
                            viewModel: adminReseniasViewModel,
                            userName: userName,
                            onOpenDrawer: openDrawer,
                            onTapProfile: { selectSection(.perfil) }
                        )

                    case .perfil:
                        AdminProfileView(
                            viewModel: adminProfileViewModel,
                            onOpenDrawer: openDrawer
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Dark Bottom Tab Bar (Inicio, Películas, Rentas, Perfil)
                adminBottomTabBar
            }
            .background(Theme.background.ignoresSafeArea())

            // Full-screen Lateral Admin Drawer
            AdminDrawerView(
                isOpen: $isDrawerOpen,
                selectedSection: $selectedSection,
                userName: userName,
                roleDisplayTitle: roleDisplayTitle
            )
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Bottom Tab Bar

    private var adminBottomTabBar: some View {
        HStack(spacing: 0) {
            ForEach(AdminSection.bottomBarTabs) { tab in
                let isSelected = selectedSection == tab

                Button {
                    selectSection(tab)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 20, weight: isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? Theme.accentRed : Theme.textMuted)

                        Text(tab.tabTitle)
                            .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Theme.accentRed : Theme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(
            Color(hex: "#141414")
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.surfaceBorder)
                .frame(height: 1)
        }
    }

    private func openDrawer() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            isDrawerOpen = true
        }
    }

    private func selectSection(_ section: AdminSection) {
        withAnimation(.easeInOut(duration: 0.16)) {
            selectedSection = section
        }
    }
}

#Preview {
    AdminTabView()
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
