//
//  RegisterView.swift
//  CineClub
//

import SwiftUI

struct RegisterView: View {
    @ObservedObject var viewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var nombreCompleto: String = ""
    @State private var correo: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""

    var body: some View {
        ZStack {
            Theme.background
                .ignoresSafeArea()

            RadialGradient(
                colors: [Theme.accentRed.opacity(0.12), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 320
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {
                    // Brand Header
                    VStack(spacing: 12) {
                        CineClubLogoView(size: .regular)
                            .padding(.top, 12)

                        VStack(spacing: 6) {
                            Text("Crea tu cuenta")
                                .font(Theme.Typography.display)
                                .foregroundStyle(Theme.textPrimary)

                            Text("Únete a CineClub y reserva tus películas favoritas")
                                .font(Theme.Typography.body)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                    }

                    // Form Fields
                    VStack(spacing: 14) {
                        CineClubInputField(
                            icon: "person",
                            placeholder: "Nombre completo",
                            text: $nombreCompleto,
                            textContentType: .name,
                            autocapitalization: .words
                        )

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
                            textContentType: .newPassword
                        )

                        CineClubInputField(
                            icon: "lock.shield",
                            placeholder: "Confirmar contraseña",
                            text: $confirmPassword,
                            isSecure: true,
                            textContentType: .newPassword
                        )

                        if let errorMessage = viewModel.errorMessage {
                            errorBanner(message: errorMessage)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        Button {
                            Task {
                                await viewModel.register(
                                    nombreCompleto: nombreCompleto,
                                    correo: correo,
                                    password: password,
                                    confirmPassword: confirmPassword
                                )
                            }
                        } label: {
                            if viewModel.isLoading {
                                HStack(spacing: 10) {
                                    ProgressView()
                                        .tint(.white)
                                    Text("Creando cuenta...")
                                }
                            } else {
                                Text("Crear cuenta")
                            }
                        }
                        .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitDisabled))
                        .disabled(isSubmitDisabled)
                        .padding(.top, 8)
                    }

                    // Footer Link Back to Login
                    HStack(spacing: 6) {
                        Text("¿Ya tienes cuenta?")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textSecondary)

                        Button("Iniciar Sesión") {
                            viewModel.clearError()
                            dismiss()
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.accentRed)
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    viewModel.clearError()
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Volver")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .onChange(of: nombreCompleto) { _, _ in clearErrorIfNeeded() }
        .onChange(of: correo) { _, _ in clearErrorIfNeeded() }
        .onChange(of: password) { _, _ in clearErrorIfNeeded() }
        .onChange(of: confirmPassword) { _, _ in clearErrorIfNeeded() }
        .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
    }

    private var isSubmitDisabled: Bool {
        viewModel.isLoading
            || nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || password.isEmpty
            || confirmPassword.isEmpty
    }

    private func clearErrorIfNeeded() {
        if viewModel.errorMessage != nil {
            viewModel.clearError()
        }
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
    NavigationStack {
        RegisterView(viewModel: AuthViewModel())
    }
    .preferredColorScheme(.dark)
}
