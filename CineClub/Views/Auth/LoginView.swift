//
//  LoginView.swift
//  CineClub
//

import SwiftUI

struct LoginView: View {
    @ObservedObject var viewModel: AuthViewModel

    @State private var correo: String = ""
    @State private var password: String = ""
    @State private var showRegister: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                    .ignoresSafeArea()

                // Subtle ambient cinema glow behind the brand mark
                RadialGradient(
                    colors: [Theme.accentRed.opacity(0.14), .clear],
                    center: .top,
                    startRadius: 10,
                    endRadius: 340
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        Spacer(minLength: 36)

                        // Brand Header
                        VStack(spacing: 12) {
                            CineClubLogoView(size: .large, verticalLayout: true)

                            Text("Renta películas físicas en mostrador")
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }

                        // Form Card
                        VStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("INICIAR SESIÓN")
                                    .font(Theme.Typography.sectionKicker)
                                    .tracking(1.4)
                                    .foregroundStyle(Theme.textMuted)

                                Text("Bienvenido de vuelta")
                                    .font(Theme.Typography.title)
                                    .foregroundStyle(Theme.textPrimary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 4)

                            CineClubInputField(
                                icon: "envelope",
                                placeholder: "Correo electrónico",
                                text: $correo,
                                keyboardType: .emailAddress,
                                textContentType: .emailAddress
                            )

                            CineClubInputField(
                                icon: "lock",
                                placeholder: "Contraseña",
                                text: $password,
                                isSecure: true,
                                textContentType: .password
                            )

                            if let errorMessage = viewModel.errorMessage {
                                errorBanner(message: errorMessage)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }

                            Button {
                                Task {
                                    await viewModel.login(correo: correo, password: password)
                                }
                            } label: {
                                if viewModel.isLoading {
                                    HStack(spacing: 10) {
                                        ProgressView()
                                            .tint(.white)
                                        Text("Iniciando sesión...")
                                    }
                                } else {
                                    Text("Iniciar Sesión")
                                }
                            }
                            .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitDisabled))
                            .disabled(isSubmitDisabled)
                            .padding(.top, 8)
                        }

                        // Footer Link to Register
                        HStack(spacing: 6) {
                            Text("¿Aún no tienes cuenta?")
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.textSecondary)

                            Button("Crear cuenta") {
                                viewModel.clearError()
                                showRegister = true
                            }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.accentRed)
                        }
                        .padding(.top, 4)

                        Spacer(minLength: 24)
                    }
                    .padding(.horizontal, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationDestination(isPresented: $showRegister) {
                RegisterView(viewModel: viewModel)
            }
            .onChange(of: correo) { _, _ in
                if viewModel.errorMessage != nil { viewModel.clearError() }
            }
            .onChange(of: password) { _, _ in
                if viewModel.errorMessage != nil { viewModel.clearError() }
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
        }
    }

    private var isSubmitDisabled: Bool {
        viewModel.isLoading
            || correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || password.isEmpty
    }

    private func errorBanner(message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(Theme.statusRed)
                .padding(.top, 1)

            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.statusRed)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                .fill(Theme.statusRed.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                        .stroke(Theme.statusRed.opacity(0.32), lineWidth: 1)
                )
        )
    }
}

#Preview {
    LoginView(viewModel: AuthViewModel())
        .preferredColorScheme(.dark)
}
