//
//  PeliculaDetailView.swift
//  CineClub
//

import SwiftUI

struct PeliculaDetailView: View {
    let initialPelicula: Pelicula
    @ObservedObject var viewModel: CatalogoViewModel

    @AppStorage("userId") private var userId: Int = 0

    @State private var showReviewForm: Bool = false
    @State private var reviewRating: Int = 5
    @State private var reviewComment: String = ""

    private var pelicula: Pelicula {
        if let detail = viewModel.selectedPeliculaDetail, detail.id == initialPelicula.id {
            return detail
        }
        return initialPelicula
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    heroHeader

                    VStack(alignment: .leading, spacing: 22) {
                        titleAndRatingSection
                        metadataGrid
                        synopsisSection
                        reviewsSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 36)
                }
            }
            .ignoresSafeArea(edges: .top)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .task(id: initialPelicula.id) {
            await viewModel.loadPeliculaDetail(pelicula: initialPelicula)
        }
    }

    // MARK: - Hero Poster Header

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: pelicula.resolvedPosterURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    posterPlaceholder(showSpinner: true)
                case .failure:
                    posterPlaceholder(showSpinner: false)
                @unknown default:
                    posterPlaceholder(showSpinner: false)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 390)
            .clipped()

            // Cinematic gradient scrim into #121212
            LinearGradient(
                stops: [
                    .init(color: Theme.background.opacity(0.55), location: 0.0),
                    .init(color: .clear, location: 0.35),
                    .init(color: Theme.background.opacity(0.85), location: 0.78),
                    .init(color: Theme.background, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Status badge & Price highlight
            HStack(alignment: .bottom) {
                AvailabilityPillView(isAvailable: pelicula.estaDisponible)

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("RENTA SEMANAL")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.textSecondary)

                    Text(Theme.formatMXN(pelicula.precioSemanal))
                        .font(Theme.Typography.monoLarge)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                        .fill(Color.black.opacity(0.65))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .frame(height: 390)
    }

    private func posterPlaceholder(showSpinner: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#232323"), Theme.surface, Theme.background],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if showSpinner {
                ProgressView()
                    .tint(Theme.accentRed)
            } else {
                Image(systemName: "film")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(Theme.textMuted.opacity(0.6))
            }
        }
    }

    // MARK: - Title & Rating

    private var titleAndRatingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(pelicula.titulo)
                .font(Theme.Typography.display)
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color(hex: "#F5C518"))
                    Text(pelicula.formattedRating)
                        .font(Theme.Typography.monoBody)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Theme.surface)
                        .overlay(Capsule().stroke(Theme.surfaceBorder, lineWidth: 1))
                )

                if pelicula.anio > 0 {
                    Text("\(pelicula.anio)")
                        .font(Theme.Typography.monoBody)
                        .foregroundStyle(Theme.textSecondary)
                }

                Text("•")
                    .foregroundStyle(Theme.textMuted)

                Text(pelicula.genero)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)

                if let duracion = pelicula.duracionMinutos, duracion > 0 {
                    Text("•")
                        .foregroundStyle(Theme.textMuted)
                    Text("\(duracion) min")
                        .font(Theme.Typography.monoCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    // MARK: - Key Metadata Grid

    private var metadataGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            infoTile(
                icon: "megaphone",
                label: "DIRECTOR",
                value: pelicula.director,
                isMonospaced: false,
                accentColor: Theme.textPrimary
            )

            infoTile(
                icon: "calendar",
                label: "AÑO DE ESTRENO",
                value: pelicula.anio > 0 ? "\(pelicula.anio)" : "—",
                isMonospaced: true,
                accentColor: Theme.textPrimary
            )

            infoTile(
                icon: "opticaldisc",
                label: "STOCK EN MOSTRADOR",
                value: stockSummary,
                isMonospaced: true,
                accentColor: pelicula.estaDisponible ? Theme.statusGreen : Theme.statusRed
            )

            infoTile(
                icon: "tag",
                label: "PRECIO SEMANAL",
                value: Theme.formatMXN(pelicula.precioSemanal),
                isMonospaced: true,
                accentColor: Theme.textPrimary
            )
        }
    }

    private var stockSummary: String {
        if let total = pelicula.stockTotal, total > 0 {
            return "\(pelicula.stockDisponible)/\(total) copias"
        }
        return "\(pelicula.stockDisponible) \(pelicula.stockDisponible == 1 ? "copia" : "copias")"
    }

    private func infoTile(
        icon: String,
        label: String,
        value: String,
        isMonospaced: Bool,
        accentColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.accentRed)
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)
            }

            Text(value)
                .font(isMonospaced ? Theme.Typography.monoBody : Theme.Typography.headline)
                .foregroundStyle(accentColor)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Synopsis

    private var synopsisSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SINOPSIS")
                .font(Theme.Typography.sectionKicker)
                .tracking(1.4)
                .foregroundStyle(Theme.textMuted)

            Text(pelicula.sinopsis.isEmpty ? "Sin sinopsis disponible por el momento." : pelicula.sinopsis)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    // MARK: - Reviews Section

    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("COMUNIDAD")
                        .font(Theme.Typography.sectionKicker)
                        .tracking(1.4)
                        .foregroundStyle(Theme.textMuted)

                    Text("Reseñas (\(viewModel.resenias.count))")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.textPrimary)
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        showReviewForm.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showReviewForm ? "xmark" : "square.and.pencil")
                            .font(.system(size: 13, weight: .semibold))
                        Text(showReviewForm ? "Cancelar" : "Escribir reseña")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(showReviewForm ? Theme.surfaceElevated : Theme.accentRed)
                    )
                }
                .buttonStyle(.plain)
            }

            // Success / Error Feedback Banners
            if let successMessage = viewModel.reviewSuccessMessage {
                feedbackBanner(message: successMessage, color: Theme.statusGreen, icon: "checkmark.circle.fill")
            }

            if let errorMessage = viewModel.detailErrorMessage {
                feedbackBanner(message: errorMessage, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
            }

            // Expandable Review Composer
            if showReviewForm {
                reviewComposerCard
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Review List
            if viewModel.isLoadingDetail && viewModel.resenias.isEmpty {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(Theme.accentRed)
                        .padding(.vertical, 24)
                    Spacer()
                }
            } else if viewModel.resenias.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "star.bubble")
                        .font(.system(size: 32))
                        .foregroundStyle(Theme.textMuted)
                    Text("Aún no hay reseñas")
                        .font(Theme.Typography.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Sé el primero en calificar esta película y compartir tu opinión con el club.")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                        .fill(Theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                .stroke(Theme.surfaceBorder, lineWidth: 1)
                        )
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.resenias) { resenia in
                        reviewCard(resenia)
                    }
                }
            }
        }
    }

    private var reviewComposerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Tu calificación")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.textPrimary)

            // Interactive 1–5 Star Selector
            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.7)) {
                            reviewRating = star
                        }
                    } label: {
                        Image(systemName: star <= reviewRating ? "star.fill" : "star")
                            .font(.system(size: 28))
                            .foregroundStyle(star <= reviewRating ? Color(hex: "#F5C518") : Theme.textMuted)
                            .scaleEffect(star == reviewRating ? 1.12 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(star) estrellas")
                }

                Spacer()

                Text("\(reviewRating)/5")
                    .font(Theme.Typography.monoBody)
                    .foregroundStyle(Theme.textSecondary)
            }

            ZStack(alignment: .topLeading) {
                if reviewComment.isEmpty {
                    Text("¿Qué te pareció la película? Cuéntale a otros miembros...")
                        .font(Theme.Typography.body)
                        .foregroundStyle(Theme.textMuted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                }

                TextEditor(text: $reviewComment)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 96)
                    .padding(6)
            }
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                    .fill(Theme.background)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.small, style: .continuous)
                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                    )
            )

            Button {
                Task {
                    let success = await viewModel.submitResenia(
                        idPelicula: pelicula.id,
                        idUsuario: userId,
                        comentario: reviewComment,
                        rating: reviewRating
                    )
                    if success {
                        reviewComment = ""
                        reviewRating = 5
                        withAnimation(.easeOut(duration: 0.2)) {
                            showReviewForm = false
                        }
                    }
                }
            } label: {
                if viewModel.isSubmittingReview {
                    HStack(spacing: 8) {
                        ProgressView().tint(.white)
                        Text("Publicando...")
                    }
                } else {
                    Text("Publicar reseña")
                }
            }
            .buttonStyle(
                CineClubPrimaryButtonStyle(
                    isDisabled: viewModel.isSubmittingReview
                        || reviewComment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            )
            .disabled(
                viewModel.isSubmittingReview
                    || reviewComment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            )
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.large, style: .continuous)
                        .stroke(Theme.accentRed.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private func reviewCard(_ resenia: Resenia) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                AvatarBadgeView(fullName: resenia.nombreUsuario, size: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text(resenia.nombreUsuario)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)

                    Text(resenia.formattedFecha)
                        .font(Theme.Typography.monoCaption)
                        .foregroundStyle(Theme.textMuted)
                }

                Spacer()

                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: star <= resenia.rating ? "star.fill" : "star")
                            .font(.system(size: 11))
                            .foregroundStyle(star <= resenia.rating ? Color(hex: "#F5C518") : Theme.textMuted.opacity(0.45))
                    }
                }
            }

            Text(resenia.comentario)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(3)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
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
                        .stroke(color.opacity(0.32), lineWidth: 1)
                )
        )
    }
}

// MARK: - Availability Pill (Poster & Detail)

struct AvailabilityPillView: View {
    let isAvailable: Bool

    var body: some View {
        Text(isAvailable ? "Disponible" : "Agotada")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(isAvailable ? Theme.statusGreen : Theme.statusRed)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isAvailable ? Color(hex: "#0D2A19").opacity(0.90) : Color(hex: "#2E1012").opacity(0.92))
                    .overlay(
                        Capsule()
                            .stroke(
                                (isAvailable ? Theme.statusGreen : Theme.statusRed).opacity(0.28),
                                lineWidth: 0.8
                            )
                    )
            )
    }
}

#Preview {
    NavigationStack {
        PeliculaDetailView(
            initialPelicula: Pelicula.previewSamples[0],
            viewModel: CatalogoViewModel()
        )
    }
    .preferredColorScheme(.dark)
}
