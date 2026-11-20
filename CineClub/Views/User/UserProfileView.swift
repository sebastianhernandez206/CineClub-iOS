//
//  UserProfileView.swift
//  CineClub
//

import SwiftUI

struct UserProfileView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @ObservedObject var viewModel: ProfileViewModel

    let onOpenDrawer: () -> Void

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    headerBar
                    profileIdentityRow
                    formCard
                    logoutButton
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.loadProfile()
            }
        }
        .task {
            await viewModel.loadProfile()
        }
        .onChange(of: viewModel.nombreCompleto) { _, _ in clearFeedbackOnEdit() }
        .onChange(of: viewModel.correo) { _, _ in clearFeedbackOnEdit() }
        .onChange(of: viewModel.nuevaPassword) { _, _ in clearFeedbackOnEdit() }
        .animation(.easeInOut(duration: 0.2), value: viewModel.successMessage)
        .animation(.easeInOut(duration: 0.2), value: viewModel.errorMessage)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 14) {
            Button(action: onOpenDrawer) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 32, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Abrir menú lateral")

            VStack(alignment: .leading, spacing: 2) {
                Text("CUENTA CINECLUB")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Mi Perfil")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
            }

            Spacer()

            if viewModel.isLoading {
                ProgressView()
                    .tint(Theme.accentRed)
            }
        }
    }

    // MARK: - Large Avatar & Member Identity

    private var profileIdentityRow: some View {
        HStack(spacing: 16) {
            AvatarBadgeView(fullName: viewModel.nombreCompleto, size: 68)

            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.nombreCompleto.isEmpty ? "Miembro CineClub" : viewModel.nombreCompleto)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)

                Text(viewModel.memberSinceText)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(Theme.textMuted)
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 2)
    }

    // MARK: - Form Card

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Nombre completo
            VStack(alignment: .leading, spacing: 8) {
                Text("Nombre completo")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)

                ProfileInputField(
                    icon: "person",
                    placeholder: "Tu nombre completo",
                    text: $viewModel.nombreCompleto,
                    textContentType: .name,
                    autocapitalization: .words
                )
            }

            // Correo electrónico
            VStack(alignment: .leading, spacing: 8) {
                Text("Correo electrónico")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)

                ProfileInputField(
                    icon: "envelope",
                    placeholder: "correo@ejemplo.com",
                    text: $viewModel.correo,
                    keyboardType: .emailAddress,
                    textContentType: .emailAddress
                )
            }

            // Divider
            Rectangle()
                .fill(Theme.surfaceBorder)
                .frame(height: 1)
                .padding(.vertical, 4)

            // Optional Password Section
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Text("Cambiar contraseña")
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)

                    Text("(opcional)")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(Theme.textMuted)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Nueva contraseña")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)

                    ProfileInputField(
                        icon: "lock",
                        placeholder: "Dejar vacío para no cambiar",
                        text: $viewModel.nuevaPassword,
                        isSecure: true,
                        textContentType: .newPassword
                    )
                }
            }

            // Success / Error Feedback
            if let successMessage = viewModel.successMessage {
                feedbackBanner(
                    message: successMessage,
                    color: Theme.statusGreen,
                    icon: "checkmark.circle.fill"
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            if let errorMessage = viewModel.errorMessage {
                feedbackBanner(
                    message: errorMessage,
                    color: Theme.statusRed,
                    icon: "exclamationmark.circle.fill"
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Save Button
            Button {
                Task {
                    await viewModel.saveChanges()
                }
            } label: {
                if viewModel.isSaving {
                    HStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text("Guardando cambios...")
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                        Text("Guardar cambios")
                    }
                }
            }
            .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSaveDisabled))
            .disabled(isSaveDisabled)
            .padding(.top, 4)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(hex: "#19191B"))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Logout Button

    private var logoutButton: some View {
        Button {
            authViewModel.logout()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 16, weight: .semibold))
                Text("Cerrar sesión")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(Color(hex: "#FF5A5F"))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(hex: "#1C1112"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.accentRed.opacity(0.35), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var isSaveDisabled: Bool {
        viewModel.isSaving
            || viewModel.nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || viewModel.correo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func clearFeedbackOnEdit() {
        if viewModel.errorMessage != nil {
            viewModel.errorMessage = nil
        }
    }

    private func feedbackBanner(message: String, color: Color, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                .fill(color.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                        .stroke(color.opacity(0.32), lineWidth: 1)
                )
        )
    }
}

// MARK: - Profile Form Input (darker inner surface for contrast inside form card)

private struct ProfileInputField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var autocapitalization: TextInputAutocapitalization = .never

    @State private var isPasswordVisible: Bool = false
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isFocused ? Theme.accentRed : Theme.textMuted)
                .frame(width: 22)

            Group {
                if isSecure && !isPasswordVisible {
                    SecureField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
                    )
                } else {
                    TextField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
                    )
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(autocapitalization)
                    .autocorrectionDisabled()
                }
            }
            .textContentType(textContentType)
            .font(Theme.Typography.body)
            .foregroundStyle(Theme.textPrimary)
            .focused($isFocused)

            if isSecure && !text.isEmpty {
                Button {
                    isPasswordVisible.toggle()
                } label: {
                    Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: "#131315"))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    isFocused ? Theme.accentRed.opacity(0.65) : Theme.surfaceBorder,
                    lineWidth: isFocused ? 1.2 : 1
                )
        )
        .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}

#Preview {
    let vm = ProfileViewModel()
    vm.nombreCompleto = "Laura Mendoza"
    vm.correo = "laura@cineclub.mx"
    vm.memberSinceText = "Miembro desde abril de 2024"
    return UserProfileView(viewModel: vm, onOpenDrawer: {})
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
}
