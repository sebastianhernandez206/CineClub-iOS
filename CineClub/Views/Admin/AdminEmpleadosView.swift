//
//  AdminEmpleadosView.swift
//  CineClub
//

import SwiftUI

struct AdminEmpleadosView: View {
    @ObservedObject var viewModel: AdminEmpleadosViewModel
    @AppStorage("userId") private var currentEmployeeId: Int = 0

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    @State private var showCreateSheet: Bool = false
    @State private var empleadoToEdit: Empleado?
    @State private var empleadoToDelete: Empleado?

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

                    if let error = viewModel.errorMessage, !viewModel.empleados.isEmpty {
                        feedbackBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    empleadosListCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.fetchEmpleados()
            }
        }
        // Create Staff Sheet
        .sheet(isPresented: $showCreateSheet) {
            AdminEmpleadoFormSheet(
                empleadoToEdit: nil,
                canDelete: false,
                isSubmitting: viewModel.isSubmitting,
                onSave: { nombre, correo, puesto, password in
                    await viewModel.createEmpleado(
                        nombreCompleto: nombre,
                        correo: correo,
                        password: password ?? "",
                        puesto: puesto
                    )
                },
                onRequestDelete: nil
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Detail / Edit Staff Sheet
        .sheet(item: $empleadoToEdit) { empleado in
            AdminEmpleadoFormSheet(
                empleadoToEdit: empleado,
                canDelete: empleado.id != currentEmployeeId,
                isSubmitting: viewModel.isSubmitting,
                onSave: { nombre, correo, puesto, password in
                    await viewModel.updateEmpleado(
                        id: empleado.id,
                        nombreCompleto: nombre,
                        correo: correo,
                        password: password,
                        puesto: puesto
                    )
                },
                onRequestDelete: {
                    empleadoToEdit = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        empleadoToDelete = empleado
                    }
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        // Delete Confirmation Alert
        .alert(
            "Dar de baja empleado",
            isPresented: Binding(
                get: { empleadoToDelete != nil },
                set: { if !$0 { empleadoToDelete = nil } }
            ),
            presenting: empleadoToDelete
        ) { empleado in
            Button("Cancelar", role: .cancel) {
                empleadoToDelete = nil
            }
            Button("Dar de baja", role: .destructive) {
                let targetId = empleado.id
                empleadoToDelete = nil
                Task {
                    _ = await viewModel.deleteEmpleado(id: targetId)
                }
            }
        } message: { empleado in
            Text("¿Seguro que deseas dar de baja a \"\(empleado.nombreCompleto)\" del equipo administrativo?")
        }
        .task {
            if viewModel.empleados.isEmpty {
                await viewModel.fetchEmpleados()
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

                Text("Empleados")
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
                    prompt: Text("Buscar empleados").foregroundStyle(Theme.textMuted)
                )
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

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
            .accessibilityLabel("Registrar nuevo empleado")
        }
    }

    // MARK: - List Card

    @ViewBuilder
    private var empleadosListCard: some View {
        let items = viewModel.filteredEmpleados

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

                Text("Error al cargar empleados")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task { await viewModel.fetchEmpleados() }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if items.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "person.badge.shield.checkmark")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text("Sin empleados registrados")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Registra personal administrativo con el botón +.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, empleado in
                    Button {
                        viewModel.clearMessages()
                        empleadoToEdit = empleado
                    } label: {
                        DirectoryPersonRowView(
                            fullName: empleado.nombreCompleto,
                            email: empleado.correo,
                            isActive: empleado.activo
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

// MARK: - Empleado Create / Edit / Baja Sheet

private struct AdminEmpleadoFormSheet: View {
    let empleadoToEdit: Empleado?
    let canDelete: Bool
    let isSubmitting: Bool
    let onSave: (String, String, String?, String?) async -> Bool
    let onRequestDelete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    @State private var nombreCompleto: String
    @State private var correo: String
    @State private var puesto: String
    @State private var password: String = ""
    @State private var validationError: String?

    private var isEditing: Bool { empleadoToEdit != nil }

    init(
        empleadoToEdit: Empleado?,
        canDelete: Bool,
        isSubmitting: Bool,
        onSave: @escaping (String, String, String?, String?) async -> Bool,
        onRequestDelete: (() -> Void)?
    ) {
        self.empleadoToEdit = empleadoToEdit
        self.canDelete = canDelete
        self.isSubmitting = isSubmitting
        self.onSave = onSave
        self.onRequestDelete = onRequestDelete

        _nombreCompleto = State(initialValue: empleadoToEdit?.nombreCompleto ?? "")
        _correo = State(initialValue: empleadoToEdit?.correo ?? "")
        _puesto = State(initialValue: empleadoToEdit?.puesto ?? "")
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(isEditing ? "DETALLE DE EMPLEADO · ID #\(empleadoToEdit?.id ?? 0)" : "EQUIPO CINECLUB")
                                .font(Theme.Typography.sectionKicker)
                                .tracking(1.5)
                                .foregroundStyle(Theme.textMuted)

                            Text(isEditing ? "Editar empleado" : "Nuevo empleado")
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
                                placeholder: "Ej. Diego Castillo",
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
                                placeholder: "staff@cineclub.mx",
                                text: $correo,
                                keyboardType: .emailAddress,
                                textContentType: .emailAddress
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Puesto o cargo (opcional)")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)

                            CineClubInputField(
                                icon: "briefcase",
                                placeholder: "Ej. Mostrador, Administradora",
                                text: $puesto,
                                autocapitalization: .words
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
                                Text(isEditing ? "Guardar cambios" : "Registrar empleado")
                            }
                        }
                    }
                    .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitting))
                    .disabled(isSubmitting)

                    if isEditing, canDelete, let onRequestDelete {
                        Button(action: onRequestDelete) {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                Text("Dar de baja empleado")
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
        let trimmedPuesto = puesto.trimmingCharacters(in: .whitespacesAndNewlines)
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
            let ok = await onSave(
                trimmedName,
                trimmedEmail,
                trimmedPuesto.isEmpty ? nil : trimmedPuesto,
                trimmedPassword.isEmpty ? nil : trimmedPassword
            )
            if ok { dismiss() }
        }
    }
}

#Preview {
    let vm = AdminEmpleadosViewModel()
    vm.empleados = Empleado.previewSamples
    return AdminEmpleadosView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
