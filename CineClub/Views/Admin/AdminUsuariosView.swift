//
//  AdminUsuariosView.swift
//  CineClub
//

import SwiftUI

struct AdminUsuariosView: View {
    @ObservedObject var viewModel: AdminUsuariosViewModel

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void
    var onUsuariosChanged: (() -> Void)? = nil

    @State private var showCreateSheet: Bool = false
    @State private var usuarioToEdit: UserProfile?
    @State private var usuarioToDelete: UserProfile?
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerBar
                    searchAndAddRow

                    if let success = viewModel.successMessage {
                        feedbackBanner(message: success, color: Theme.statusGreen, icon: "checkmark.circle.fill")
                    }

                    if let error = viewModel.errorMessage, !viewModel.usuarios.isEmpty {
                        feedbackBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    usuariosListCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.fetchUsuarios()
            }
        }
        // Create User Sheet
        .sheet(isPresented: $showCreateSheet) {
            AdminUsuarioFormSheet(
                usuarioToEdit: nil,
                isSubmitting: viewModel.isSubmitting,
                onSave: { nombre, correo, password in
                    let ok = await viewModel.createUsuario(
                        nombreCompleto: nombre,
                        correo: correo,
                        password: password ?? ""
                    )
                    if ok { onUsuariosChanged?() }
                    return ok
                },
                onRequestDelete: nil
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Detail / Edit User Sheet
        .sheet(item: $usuarioToEdit) { usuario in
            AdminUsuarioFormSheet(
                usuarioToEdit: usuario,
                isSubmitting: viewModel.isSubmitting,
                onSave: { nombre, correo, password in
                    let ok = await viewModel.updateUsuario(
                        id: usuario.id,
                        nombreCompleto: nombre,
                        correo: correo,
                        password: password
                    )
                    if ok { onUsuariosChanged?() }
                    return ok
                },
                onRequestDelete: {
                    usuarioToEdit = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        usuarioToDelete = usuario
                    }
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Delete Confirmation Alert
        .alert(
            "Eliminar usuario",
            isPresented: Binding(
                get: { usuarioToDelete != nil },
                set: { if !$0 { usuarioToDelete = nil } }
            ),
            presenting: usuarioToDelete
        ) { usuario in
            Button("Cancelar", role: .cancel) {
                usuarioToDelete = nil
            }
            Button("Eliminar", role: .destructive) {
                let targetId = usuario.id
                usuarioToDelete = nil
                Task {
                    let deleted = await viewModel.deleteUsuario(id: targetId)
                    if deleted { onUsuariosChanged?() }
                }
            }
        } message: { usuario in
            Text("¿Seguro que deseas eliminar la cuenta de \"\(usuario.nombreCompleto)\"? Esta acción no se puede deshacer.")
        }
        .task {
            if viewModel.usuarios.isEmpty {
                await viewModel.fetchUsuarios()
            }
        }
        .onChange(of: viewModel.searchText) { _, newValue in
            searchTask?.cancel()
            searchTask = Task {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                await viewModel.fetchUsuarios(nombre: newValue)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.successMessage)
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
                Text(viewModel.activeCountLabel)
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Usuarios")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
            }

            Spacer()

            Button(action: onTapProfile) {
                AvatarBadgeView(fullName: userName, size: 44)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Search + Red "+" Button

    private var searchAndAddRow: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textMuted)

                TextField(
                    "",
                    text: $viewModel.searchText,
                    prompt: Text("Buscar usuarios").foregroundStyle(Theme.textMuted)
                )
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit {
                    searchTask?.cancel()
                    Task { await viewModel.fetchUsuarios() }
                }

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(hex: "#181818"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )

            Button {
                viewModel.clearMessages()
                showCreateSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.accentRed)
                    )
                    .shadow(color: Theme.accentRed.opacity(0.35), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Registrar nuevo usuario")
        }
    }

    // MARK: - List Card

    @ViewBuilder
    private var usuariosListCard: some View {
        let items = viewModel.filteredUsuarios

        if viewModel.isLoading && items.isEmpty {
            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { index in
                    DirectorySkeletonRow()
                    if index < 3 {
                        Rectangle().fill(Theme.surfaceBorder).frame(height: 1).padding(.horizontal, 16)
                    }
                }
            }
            .background(directoryCardBackground)
        } else if let errorMessage = viewModel.errorMessage, items.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.statusRed)

                Text("Error al cargar usuarios")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task { await viewModel.fetchUsuarios() }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if items.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "person.2.slash")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text("Sin usuarios registrados")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Registra nuevos miembros desde mostrador con el botón +.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, usuario in
                    Button {
                        viewModel.clearMessages()
                        usuarioToEdit = usuario
                    } label: {
                        DirectoryPersonRowView(
                            fullName: usuario.nombreCompleto,
                            email: usuario.correo,
                            isActive: usuario.activo
                        )
                    }
                    .buttonStyle(.plain)

                    if index < items.count - 1 {
                        Rectangle()
                            .fill(Theme.surfaceBorder)
                            .frame(height: 1)
                            .padding(.horizontal, 16)
                    }
                }
            }
            .background(directoryCardBackground)
        }
    }

    private var directoryCardBackground: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color(hex: "#19191B"))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )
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
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Shared Directory Row & Dark Initials Avatar (used by Usuarios & Empleados)

struct DirectoryPersonRowView: View {
    let fullName: String
    let email: String
    let isActive: Bool

    var body: some View {
        HStack(spacing: 14) {
            DarkInitialsAvatarView(fullName: fullName, size: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(fullName.isEmpty ? "Sin nombre" : fullName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)

                Text(email)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(isActive ? "Activa" : "Inactiva")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isActive ? Theme.statusGreen : Theme.statusRed)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(isActive ? Color(hex: "#102E1D") : Color(hex: "#321315"))
                        .overlay(
                            Capsule()
                                .stroke(
                                    (isActive ? Theme.statusGreen : Theme.statusRed).opacity(0.24),
                                    lineWidth: 0.8
                                )
                        )
                )

            Image(systemName: "chevron.right")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Theme.textMuted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .contentShape(Rectangle())
    }
}

struct DarkInitialsAvatarView: View {
    let fullName: String
    var size: CGFloat = 46

    private var initials: String {
        let parts = fullName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })

        if parts.count >= 2,
           let first = parts.first?.first,
           let second = parts.dropFirst().first?.first {
            return "\(first)\(second)".uppercased()
        } else if let firstWord = parts.first, !firstWord.isEmpty {
            return String(firstWord.prefix(2)).uppercased()
        }
        return "CC"
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(hex: "#2B2B2E"))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )

            Text(initials)
                .font(.system(size: size * 0.34, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct DirectorySkeletonRow: View {
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.surfaceElevated)
                .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 130, height: 15)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(width: 170, height: 12)
            }

            Spacer()

            Capsule()
                .fill(Theme.surfaceElevated)
                .frame(width: 64, height: 24)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }
}

// MARK: - Usuario Create / Edit / Delete Sheet

private struct AdminUsuarioFormSheet: View {
    let usuarioToEdit: UserProfile?
    let isSubmitting: Bool
    let onSave: (String, String, String?) async -> Bool
    let onRequestDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    @State private var nombreCompleto: String
    @State private var correo: String
    @State private var password: String = ""
    @State private var validationError: String?

    private var isEditing: Bool { usuarioToEdit != nil }

    init(
        usuarioToEdit: UserProfile?,
        isSubmitting: Bool,
        onSave: @escaping (String, String, String?) async -> Bool,
        onRequestDelete: (() -> Void)?
    ) {
        self.usuarioToEdit = usuarioToEdit
        self.isSubmitting = isSubmitting
        self.onSave = onSave
        self.onRequestDelete = onRequestDelete

        _nombreCompleto = State(initialValue: usuarioToEdit?.nombreCompleto ?? "")
        _correo = State(initialValue: usuarioToEdit?.correo ?? "")
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(isEditing ? "DETALLE DE USUARIO · ID #\(usuarioToEdit?.id ?? 0)" : "MOSTRADOR CINECLUB")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.5)
                                .foregroundStyle(Theme.textMuted)

                            Text(isEditing ? "Editar usuario" : "Nuevo usuario")
                                .font(.system(size: 26, weight: .heavy))
                                .foregroundStyle(Theme.textPrimary)
                        }

                        Spacer()

                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Nombre completo")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)

                            CineClubInputField(
                                icon: "person",
                                placeholder: "Ej. Mariana Pérez",
                                text: $nombreCompleto,
                                textContentType: .name,
                                autocapitalization: .words
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Correo electrónico")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)

                            CineClubInputField(
                                icon: "envelope",
                                placeholder: "correo@ejemplo.com",
                                text: $correo,
                                keyboardType: .emailAddress,
                                textContentType: .emailAddress
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(isEditing ? "Nueva contraseña (opcional)" : "Contraseña")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)

                            CineClubInputField(
                                icon: "lock",
                                placeholder: isEditing ? "Dejar vacío para no cambiar" : "Mínimo 6 caracteres",
                                text: $password,
                                isSecure: true,
                                textContentType: .newPassword
                            )
                        }
                    }

                    if let validationError {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(Theme.statusRed)
                            Text(validationError)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.statusRed)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                .fill(Theme.statusRed.opacity(0.12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                        .stroke(Theme.statusRed.opacity(0.3), lineWidth: 1)
                                )
                        )
                    }

                    Button {
                        submit()
                    } label: {
                        if isSubmitting {
                            HStack(spacing: 8) {
                                ProgressView().tint(.white)
                                Text("Guardando...")
                            }
                        } else {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 15, weight: .bold))
                                Text(isEditing ? "Guardar cambios" : "Registrar usuario")
                            }
                        }
                    }
                    .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitting))
                    .disabled(isSubmitting)

                    if isEditing, let onRequestDelete {
                        Button(action: onRequestDelete) {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Eliminar usuario")
                            }
                            .font(.system(size: 15.5, weight: .semibold))
                            .foregroundStyle(Theme.statusRed)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color(hex: "#1C1112"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(Theme.statusRed.opacity(0.32), lineWidth: 1)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
    }

    private func submit() {
        validationError = nil

        let trimmedName = nombreCompleto.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = correo.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedName.isEmpty else {
            validationError = "Ingresa el nombre completo."
            return
        }

        let emailParts = trimmedEmail.split(separator: "@")
        guard emailParts.count == 2, !emailParts[0].isEmpty, emailParts[1].contains(".") else {
            validationError = "Ingresa un correo electrónico válido."
            return
        }

        if !isEditing && trimmedPassword.count < 6 {
            validationError = "La contraseña debe tener al menos 6 caracteres."
            return
        }

        if isEditing && !trimmedPassword.isEmpty && trimmedPassword.count < 6 {
            validationError = "La nueva contraseña debe tener al menos 6 caracteres."
            return
        }

        Task {
            let ok = await onSave(trimmedName, trimmedEmail, trimmedPassword.isEmpty ? nil : trimmedPassword)
            if ok { dismiss() }
        }
    }
}

#Preview {
    let vm = AdminUsuariosViewModel()
    vm.usuarios = UserProfile.previewSamples
    return AdminUsuariosView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
