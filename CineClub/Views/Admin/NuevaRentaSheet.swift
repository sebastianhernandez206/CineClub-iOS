//
//  NuevaRentaSheet.swift
//  CineClub
//

import SwiftUI

struct NuevaRentaSheet: View {
    @ObservedObject var viewModel: AdminRentasViewModel
    @AppStorage("userId") private var idEmpleado: Int = 0
    @Environment(\.dismiss) private var dismiss

    var onCompleted: (() -> Void)? = nil

    @State private var currentStep: Int = 1
    @State private var clientSearchText: String = ""
    @State private var movieSearchText: String = ""
    @State private var selectedCliente: UserProfile?
    @State private var selectedPelicula: Pelicula?

    private let movieColumns: [GridItem] = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        ZStack {
            Color(hex: "#161618").ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                headerSection
                stepProgressBar

                if let errorMessage = viewModel.errorMessage {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(Theme.statusRed)
                        Text(errorMessage)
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

                // Step Content
                Group {
                    switch currentStep {
                    case 1:
                        step1SelectClient
                    case 2:
                        step2SelectMovie
                    default:
                        step3Summary
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                footerButtons
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(.dark)
        .task {
            viewModel.clearMessages()
            await viewModel.loadWizardData()
        }
    }

    // MARK: - Header & 3-Segment Progress Bar

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("PASO \(currentStep) DE 3")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Nueva Renta")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(Theme.textPrimary)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cerrar nueva renta")
        }
    }

    private var stepProgressBar: some View {
        HStack(spacing: 8) {
            ForEach(1...3, id: \.self) { step in
                Capsule()
                    .fill(step <= currentStep ? Theme.accentRed : Color.white.opacity(0.14))
                    .frame(height: 3.5)
                    .animation(.easeInOut(duration: 0.22), value: currentStep)
            }
        }
    }

    // MARK: - Paso 1: Seleccionar Cliente

    private var filteredClientes: [UserProfile] {
        let query = clientSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return viewModel.usuarios }
        return viewModel.usuarios.filter { user in
            user.nombreCompleto.lowercased().contains(query)
                || user.correo.lowercased().contains(query)
        }
    }

    private var step1SelectClient: some View {
        VStack(alignment: .leading, spacing: 14) {
            wizardSearchField(
                placeholder: "Buscar cliente por nombre o correo",
                text: $clientSearchText
            )

            if viewModel.isLoadingWizardData && viewModel.usuarios.isEmpty {
                Spacer()
                HStack {
                    Spacer()
                    ProgressView().tint(Theme.accentRed)
                    Spacer()
                }
                Spacer()
            } else if filteredClientes.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "person.slash")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.textMuted)
                    Text("No se encontraron clientes")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredClientes) { cliente in
                            let isSelected = selectedCliente?.id == cliente.id

                            Button {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    selectedCliente = cliente
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    AvatarBadgeView(fullName: cliente.nombreCompleto, size: 42)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(cliente.nombreCompleto.isEmpty ? "Usuario #\(cliente.id)" : cliente.nombreCompleto)
                                            .font(.system(size: 15.5, weight: .bold))
                                            .foregroundStyle(Theme.textPrimary)
                                            .lineLimit(1)

                                        Text(cliente.correo)
                                            .font(.system(size: 13))
                                            .foregroundStyle(Theme.textMuted)
                                            .lineLimit(1)
                                    }

                                    Spacer()

                                    if isSelected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(Theme.statusGreen)
                                    }
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(isSelected ? Theme.statusGreen.opacity(0.10) : Theme.surface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(
                                                    isSelected ? Theme.statusGreen : Theme.surfaceBorder,
                                                    lineWidth: isSelected ? 1.5 : 1
                                                )
                                        )
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Paso 2: Seleccionar Película Disponible (3-Column Poster Grid)

    private var filteredPeliculas: [Pelicula] {
        let query = movieSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return viewModel.peliculasDisponibles }
        return viewModel.peliculasDisponibles.filter { movie in
            movie.titulo.lowercased().contains(query)
                || movie.genero.lowercased().contains(query)
                || movie.director.lowercased().contains(query)
        }
    }

    private var step2SelectMovie: some View {
        VStack(alignment: .leading, spacing: 14) {
            wizardSearchField(
                placeholder: "Buscar película disponible",
                text: $movieSearchText
            )

            if viewModel.isLoadingWizardData && viewModel.peliculasDisponibles.isEmpty {
                Spacer()
                HStack {
                    Spacer()
                    ProgressView().tint(Theme.accentRed)
                    Spacer()
                }
                Spacer()
            } else if filteredPeliculas.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "film.stack")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.textMuted)
                    Text("No hay películas disponibles")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: movieColumns, spacing: 12) {
                        ForEach(filteredPeliculas) { pelicula in
                            let isSelected = selectedPelicula?.id == pelicula.id

                            Button {
                                withAnimation(.easeOut(duration: 0.16)) {
                                    selectedPelicula = pelicula
                                }
                            } label: {
                                VStack(spacing: 0) {
                                    Color(hex: "#1E1E20")
                                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                                        .overlay {
                                            AsyncImage(url: pelicula.resolvedPosterURL) { phase in
                                                switch phase {
                                                case .success(let image):
                                                    image
                                                        .resizable()
                                                        .scaledToFill()
                                                default:
                                                    ZStack {
                                                        Color(hex: "#232326")
                                                        Image(systemName: "film")
                                                            .font(.system(size: 20))
                                                            .foregroundStyle(Theme.textMuted)
                                                    }
                                                }
                                            }
                                        }
                                        .clipped()

                                    Text(pelicula.titulo)
                                        .font(.system(size: 12.5, weight: .bold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 9)
                                        .background(Color(hex: "#1A1A1C"))
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(
                                            isSelected ? Theme.accentRed : Theme.surfaceBorder,
                                            lineWidth: isSelected ? 2 : 1
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: - Paso 3: Resumen & Confirmación

    private var step3Summary: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let movie = selectedPelicula, let client = selectedCliente {
                // RESUMEN Card
                HStack(spacing: 14) {
                    AsyncImage(url: movie.resolvedPosterURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            ZStack {
                                Color(hex: "#252528")
                                Image(systemName: "film")
                                    .foregroundStyle(Theme.textMuted)
                            }
                        }
                    }
                    .frame(width: 68, height: 98)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 6) {
                        Text("RESUMEN")
                            .font(Theme.Typography.sectionKicker)
                            .tracking(1.5)
                            .foregroundStyle(Theme.textMuted)

                        Text(movie.titulo)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)

                        Text(client.nombreCompleto.isEmpty ? client.correo : client.nombreCompleto)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)

                        Text(loanDateRangeText)
                            .font(Theme.Typography.monoBody)
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.top, 2)
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )

                // Total semanal Box
                HStack {
                    Text("Total semanal")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)

                    Spacer()

                    Text(Theme.formatMXN(movie.precioSemanal))
                        .font(Theme.Typography.monoLarge)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 18)
                .frame(height: 58)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )
            }

            Spacer()
        }
    }

    private var loanDateRangeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MM/yyyy"
        let today = Date()
        let dueDate = Calendar.current.date(byAdding: .day, value: 7, to: today) ?? today
        return "\(formatter.string(from: today)) – \(formatter.string(from: dueDate))"
    }

    // MARK: - Footer Navigation Buttons

    private var footerButtons: some View {
        HStack(spacing: 12) {
            if currentStep > 1 {
                Button("Atrás") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        currentStep -= 1
                    }
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(hex: "#232326"))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )
                .disabled(viewModel.isSubmitting)
            }

            Button {
                handlePrimaryAction()
            } label: {
                if viewModel.isSubmitting {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Confirmando...")
                    }
                } else {
                    HStack(spacing: 8) {
                        Text(currentStep == 3 ? "Confirmar Préstamo" : "Continuar")
                            .multilineTextAlignment(.center)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .padding(.horizontal, 8)
                }
            }
            .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isPrimaryDisabled))
            .disabled(isPrimaryDisabled)
        }
    }

    private var isPrimaryDisabled: Bool {
        if viewModel.isSubmitting { return true }
        switch currentStep {
        case 1: return selectedCliente == nil
        case 2: return selectedPelicula == nil
        default: return selectedCliente == nil || selectedPelicula == nil
        }
    }

    private func handlePrimaryAction() {
        if currentStep < 3 {
            withAnimation(.easeInOut(duration: 0.2)) {
                currentStep += 1
            }
            return
        }

        guard let movie = selectedPelicula, let client = selectedCliente else { return }
        Task {
            let success = await viewModel.createRenta(
                idPelicula: movie.id,
                idUsuario: client.id,
                idEmpleado: idEmpleado
            )
            if success {
                onCompleted?()
                dismiss()
            }
        }
    }

    private func wizardSearchField(placeholder: String, text: Binding<String>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.textMuted)

            TextField(
                "",
                text: text,
                prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
            )
            .font(Theme.Typography.body)
            .foregroundStyle(Theme.textPrimary)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)

            if !text.wrappedValue.isEmpty {
                Button {
                    text.wrappedValue = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.textMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }
}

#Preview {
    let vm = AdminRentasViewModel()
    vm.usuarios = [
        UserProfile(id: 1, nombreCompleto: "Mariana Pérez", correo: "mariana@cineclub.mx"),
        UserProfile(id: 2, nombreCompleto: "Carlos Ruiz", correo: "carlos@cineclub.mx")
    ]
    vm.peliculasDisponibles = Pelicula.previewSamples
    return NuevaRentaSheet(viewModel: vm)
}
