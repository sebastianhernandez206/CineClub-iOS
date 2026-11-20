//
//  MainTabView.swift
//  CineClub
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @AppStorage("userName") private var userName: String = ""

    @StateObject private var catalogoViewModel = CatalogoViewModel()
    @StateObject private var misRentasViewModel = MisRentasViewModel()
    @StateObject private var misReseniasViewModel = MisReseniasViewModel()
    @StateObject private var profileViewModel = ProfileViewModel()

    @State private var selectedTab: UserTab = .catalogo
    @State private var isDrawerOpen: Bool = false

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 18/255, green: 18/255, blue: 18/255, alpha: 0.98)
        appearance.shadowColor = UIColor.white.withAlphaComponent(0.08)

        let normalColor = UIColor(red: 113/255, green: 113/255, blue: 122/255, alpha: 1.0)
        let selectedColor = UIColor(red: 229/255, green: 9/255, blue: 20/255, alpha: 1.0)

        let itemAppearances = [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ]

        for itemAppearance in itemAppearances {
            itemAppearance.normal.iconColor = normalColor
            itemAppearance.normal.titleTextAttributes = [.foregroundColor: normalColor]
            itemAppearance.selected.iconColor = selectedColor
            itemAppearance.selected.titleTextAttributes = [.foregroundColor: selectedColor]
        }

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        ZStack(alignment: .leading) {
            TabView(selection: $selectedTab) {
                CatalogoView(
                    viewModel: catalogoViewModel,
                    userName: userName,
                    onOpenDrawer: openDrawer,
                    onTapProfile: { selectedTab = .perfil }
                )
                .tag(UserTab.catalogo)
                .tabItem {
                    Label(UserTab.catalogo.title, systemImage: UserTab.catalogo.systemImage)
                }

                MisRentasView(
                    viewModel: misRentasViewModel,
                    userName: userName,
                    onOpenDrawer: openDrawer,
                    onTapProfile: { selectedTab = .perfil }
                )
                .tag(UserTab.misRentas)
                .tabItem {
                    Label(UserTab.misRentas.title, systemImage: UserTab.misRentas.systemImage)
                }

                MisReseniasView(
                    viewModel: misReseniasViewModel,
                    userName: userName,
                    onOpenDrawer: openDrawer,
                    onTapProfile: { selectedTab = .perfil }
                )
                .tag(UserTab.misResenias)
                .tabItem {
                    Label(UserTab.misResenias.title, systemImage: UserTab.misResenias.systemImage)
                }

                UserProfileView(
                    viewModel: profileViewModel,
                    onOpenDrawer: openDrawer
                )
                .tag(UserTab.perfil)
                .tabItem {
                    Label(UserTab.perfil.title, systemImage: UserTab.perfil.systemImage)
                }
            }
            .tint(Theme.accentRed)

            // Lateral Drawer overlaying the full screen including TabBar
            UserDrawerView(
                isOpen: $isDrawerOpen,
                selectedTab: $selectedTab,
                userName: userName
            )
        }
        .preferredColorScheme(.dark)
    }

    private func openDrawer() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            isDrawerOpen = true
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
