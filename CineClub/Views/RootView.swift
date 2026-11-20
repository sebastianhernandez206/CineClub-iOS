//
//  RootView.swift
//  CineClub
//

import SwiftUI

struct RootView: View {
    @AppStorage("userId") private var userId: Int = 0
    @AppStorage("userRole") private var userRole: String = ""

    @StateObject private var authViewModel = AuthViewModel()

    var body: some View {
        Group {
            if userId == 0 || userRole.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                LoginView(viewModel: authViewModel)
                    .transition(.opacity)
            } else if userRole.uppercased() == UserRole.usuario.rawValue {
                MainTabView()
                    .environmentObject(authViewModel)
                    .transition(.opacity)
            } else if userRole.uppercased() == UserRole.empleado.rawValue {
                AdminTabView()
                    .environmentObject(authViewModel)
                    .transition(.opacity)
            } else {
                LoginView(viewModel: authViewModel)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.25), value: userId)
        .animation(.easeInOut(duration: 0.25), value: userRole)
    }
}

#Preview {
    RootView()
}
