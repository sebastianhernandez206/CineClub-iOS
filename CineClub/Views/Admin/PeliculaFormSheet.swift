//
//  PeliculaFormSheet.swift
//  CineClub
//

import SwiftUI

// MARK: - Preset Covers Gallery

private struct PresetPosterOption: Identifiable {
    let id: String
    let label: String
    let url: String

    static let presets: [PresetPosterOption] = [
        PresetPosterOption(
            id: "noir",
            label: "Noir",
            url: "https://images.unsplash.com/photo-1485846234645-a62644f84728?w=600&q=80"
        ),
        PresetPosterOption(
            id: "neon",
            label: "Suspenso",
            url: "https://images.unsplash.com/photo-1518676590629-3dcbd9c5a5c9?w=600&q=80"
        ),
        PresetPosterOption(
            id: "crimson",
            label: "Acción",
            url: "https://images.unsplash.com/photo-1536440136628-849c177e76a1?w=600&q=80"
        ),
        PresetPosterOption(
            id: "drama",
            label: "Drama",
            url: "https://images.unsplash.com/photo-1478720568477-152d9b164e26?w=600&q=80"
        ),
        PresetPosterOption(
            id: "scifi",
            label: "Sci-Fi",
            url: "https://images.unsplash.com/photo-1440404653325-ab127d49abc1?w=600&q=80"
        ),
        PresetPosterOption(
            id: "classic",
            label: "Clásico",
            url: "https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=600&q=80"
        )
    ]
}

// MARK: - PeliculaFormSheet

struct PeliculaFormSheet: View {
    let peliculaToEdit: Pelicula?
    let availableGenres: [String]
    let isSubmitting: Bool
    let onSave: (PeliculaUpsertRequest) async -> Bool

    @Environment(\.dismiss) private var dismiss

    @State private var titulo: String
    @State private var director: String
    @State private var anioText: String
    @State private var genero: String
    @State private var precioText: String
    @State private var sinopsis: String
    @State private var posterURL: String
    @State private var stockDisponible: Int
    @State private var validationError: String?

    private var isEditing: Bool { peliculaToEdit != nil }

    private let suggestedGenres: [String] = [
        "Acción", "Drama", "Suspenso", "Terror", "Ciencia ficción", "Comedia", "Animación", "Documental"
    ]

    init(
        peliculaToEdit: Pelicula? = nil,
        availableGenres: [String] = [],
        isSubmitting: Bool,
        onSave: @escaping (PeliculaUpsertRequest) async -> Bool
    ) {
        self.peliculaToEdit = peliculaToEdit
        self.availableGenres = availableGenres
        self.isSubmitting = isSubmitting
        self.onSave = onSave

        if let movie = peliculaToEdit {
            _titulo = State(initialValue: movie.titulo)
            _director = State(initialValue: movie.director)
            _anioText = State(initialValue: movie.anio > 0 ? "\(movie.anio)" : "")
            _genero = State(initialValue: movie.genero)
            _precioText = State(initialValue: movie.precioSemanal > 0 ? String(format: "%.2f", movie.precioSemanal) : "")
            _sinopsis = State(initialValue: movie.sinopsis)
            _posterURL = State(initialValue: movie.posterURL ?? "")
            _stockDisponible = State(initialValue: max(0, movie.stockDisponible))
        } else {
            let currentYear = Calendar.current.component(.year, from: Date())
            _titulo = State(initialValue: "")
            _director = State(initialValue: "")
            _anioText = State(initialValue: "\(currentYear)")
            _genero = State(initialValue: "")
            _precioText = State(initialValue: "55.00")
            _sinopsis = State(initialValue: "")
            _posterURL = State(initialValue: PresetPosterOption.presets.first?.url ?? "")
            _stockDisponible = State(initialValue: 3)
        }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    sheetHeader
                    coverSelectorSection
                    formFieldsSection
                    inventoryStepperSection

                    if let validationError {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(Theme.statusRed)
                            Text(validationError)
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

                    saveButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Header

    private var sheetHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("CINECLUB")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text(isEditing ? "Editar película" : "Nueva película")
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
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(Theme.surface)
                            .overlay(Circle().stroke(Theme.surfaceBorder, lineWidth: 1))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cerrar formulario")
        }
    }

    // MARK: - Cover Selector

    private var coverSelectorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PORTADA")
                .font(Theme.Typography.sectionKicker)
                .tracking(1.5)
                .foregroundStyle(Theme.textMuted)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(PresetPosterOption.presets) { preset in
                        let isSelected = posterURL.trimmingCharacters(in: .whitespacesAndNewlines) == preset.url

                        Button {
                            withAnimation(.easeOut(duration: 0.16)) {
                                posterURL = preset.url
                            }
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                AsyncImage(url: URL(string: preset.url)) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    default:
                                        Color(hex: "#232326")
                                            .overlay(
                                                Image(systemName: "film")
                                                    .foregroundStyle(Theme.textMuted)
                                            )
                                    }
                                }
                                .frame(width: 72, height: 102)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(
                                            isSelected ? Theme.accentRed : Theme.surfaceBorder,
                                            lineWidth: isSelected ? 2 : 1
                                        )
                                )

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(Theme.accentRed)
                                        .background(Circle().fill(.white).padding(2))
                                        .offset(x: -5, y: 5)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            .padding(.horizontal, -20)
            .contentMargins(.horizontal, 20, for: .scrollContent)

            // Optional direct URL input
            VStack(alignment: .leading, spacing: 6) {
                Text("URL de portada (opcional)")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)

                FormDarkTextField(
                    placeholder: "https://ejemplo.com/poster.jpg",
                    text: $posterURL,
                    icon: "link",
                    keyboardType: .URL
                )
            }
        }
    }

    // MARK: - Form Fields

    private var formFieldsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Título
            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Título")
                FormDarkTextField(
                    placeholder: "Ej. El Último Silencio",
                    text: $titulo,
                    autocapitalization: .words
                )
            }

            // Director + Año (2 columns)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel("Director")
                    FormDarkTextField(
                        placeholder: "Ej. Sofía Morales",
                        text: $director,
                        autocapitalization: .words
                    )
                }

                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel("Año")
                    FormDarkTextField(
                        placeholder: "2025",
                        text: $anioText,
                        keyboardType: .numberPad,
                        isMonospaced: true
                    )
                }
                .frame(width: 112)
            }

            // Género + Precio semanal (2 columns)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        fieldLabel("Género")
                        Spacer()
                        Menu {
                            ForEach(mergedGenres, id: \.self) { option in
                                Button(option) {
                                    genero = option
                                }
                            }
                        } label: {
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.accentRed)
                        }
                    }

                    FormDarkTextField(
                        placeholder: "Ej. Drama",
                        text: $genero,
                        autocapitalization: .words
                    )
                }

                VStack(alignment: .leading, spacing: 6) {
                    fieldLabel("Precio semanal")
                    FormDarkTextField(
                        placeholder: "$0.00 MXN",
                        text: $precioText,
                        keyboardType: .decimalPad,
                        isMonospaced: true
                    )
                }
            }

            // Sinopsis (optional)
            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Sinopsis (opcional)")

                ZStack(alignment: .topLeading) {
                    if sinopsis.isEmpty {
                        Text("Breve descripción de la película...")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textMuted)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                    }

                    TextEditor(text: $sinopsis)
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 74)
                        .padding(8)
                }
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )
            }
        }
    }

    // MARK: - Inventory Stepper

    private var inventoryStepperSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("COPIAS EN INVENTARIO")
                .font(Theme.Typography.sectionKicker)
                .tracking(1.5)
                .foregroundStyle(Theme.textMuted)

            HStack(spacing: 0) {
                Button {
                    if stockDisponible > 0 {
                        stockDisponible -= 1
                    }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(stockDisponible > 0 ? Theme.textPrimary : Theme.textMuted.opacity(0.45))
                        .frame(width: 60, height: 54)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(stockDisponible <= 0)

                Rectangle()
                    .fill(Theme.surfaceBorder)
                    .frame(width: 1, height: 28)

                HStack(spacing: 6) {
                    Text("\(stockDisponible)")
                        .font(.system(size: 22, weight: .bold).monospaced())
                        .foregroundStyle(Theme.textPrimary)

                    Text(stockDisponible == 1 ? "copia" : "copias")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                }
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(Theme.surfaceBorder)
                    .frame(width: 1, height: 28)

                Button {
                    stockDisponible += 1
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.accentRed)
                        .frame(width: 60, height: 54)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Save Button

    private var saveButton: some View {
        Button {
            submitForm()
        } label: {
            if isSubmitting {
                HStack(spacing: 10) {
                    ProgressView().tint(.white)
                    Text("Guardando película...")
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                    Text("Guardar película")
                }
            }
        }
        .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: isSubmitting))
        .disabled(isSubmitting)
        .padding(.top, 4)
    }

    // MARK: - Validation & Submission

    private func submitForm() {
        validationError = nil

        let trimmedTitle = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedDirector = director.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedGenre = genero.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedYear = anioText.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedPrice = precioText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "MXN", with: "")
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            validationError = "Ingresa el título de la película."
            return
        }

        guard !trimmedDirector.isEmpty else {
            validationError = "Ingresa el nombre del director."
            return
        }

        guard let yearValue = Int(trimmedYear), (1888...2100).contains(yearValue) else {
            validationError = "Ingresa un año de estreno válido (ej. 2025)."
            return
        }

        guard !trimmedGenre.isEmpty else {
            validationError = "Ingresa o selecciona un género."
            return
        }

        guard let priceValue = Double(normalizedPrice), priceValue >= 0 else {
            validationError = "Ingresa un precio semanal válido en MXN."
            return
        }

        let resolvedFechaEstreno: String = {
            if let existing = peliculaToEdit?.fechaEstreno?.trimmingCharacters(in: .whitespacesAndNewlines),
               !existing.isEmpty,
               existing.hasPrefix("\(yearValue)-") {
                return existing
            }
            return String(format: "%04d-01-01", yearValue)
        }()

        let trimmedPoster = posterURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSynopsis = sinopsis.trimmingCharacters(in: .whitespacesAndNewlines)

        let request = PeliculaUpsertRequest(
            titulo: trimmedTitle,
            genero: trimmedGenre,
            director: trimmedDirector,
            fechaEstreno: resolvedFechaEstreno,
            costoRenta: priceValue,
            stockDisponible: max(0, stockDisponible),
            imagenArchivo: trimmedPoster.isEmpty ? nil : trimmedPoster,
            sinopsis: trimmedSynopsis.isEmpty ? nil : trimmedSynopsis
        )

        Task {
            let success = await onSave(request)
            if success {
                dismiss()
            }
        }
    }

    private var mergedGenres: [String] {
        var list = availableGenres.filter { $0 != "Todos" }
        for fallback in suggestedGenres where !list.contains(where: { $0.caseInsensitiveCompare(fallback) == .orderedSame }) {
            list.append(fallback)
        }
        return list
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.textSecondary)
    }
}

// MARK: - Dark Form Text Field

private struct FormDarkTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    var keyboardType: UIKeyboardType = .default
    var autocapitalization: TextInputAutocapitalization = .never
    var isMonospaced: Bool = false

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(isFocused ? Theme.accentRed : Theme.textMuted)
            }

            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
            )
            .font(isMonospaced ? Theme.Typography.monoBody : Theme.Typography.body)
            .foregroundStyle(Theme.textPrimary)
            .keyboardType(keyboardType)
            .textInputAutocapitalization(autocapitalization)
            .autocorrectionDisabled()
            .focused($isFocused)
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.surface)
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
    PeliculaFormSheet(
        peliculaToEdit: nil,
        availableGenres: ["Acción", "Drama", "Terror"],
        isSubmitting: false
    ) { _ in true }
}
