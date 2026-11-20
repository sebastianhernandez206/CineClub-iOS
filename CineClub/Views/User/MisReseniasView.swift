//
//  MisReseniasView.swift
//  CineClub
//

import SwiftUI

struct MisReseniasView: View {
    @ObservedObject var viewModel: MisReseniasViewModel
    @AppStorage("userId") private var userId: Int = 0

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    @State private var reseniaToEdit: Resenia?
    @State private var reseniaToDelete: Resenia?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerBar

                    if let feedback = viewModel.feedbackMessage {
                        statusBanner(message: feedback, color: Theme.statusGreen, icon: "checkmark.circle.fill")
                    }

                    if let error = viewModel.errorMessage, !viewModel.resenias.isEmpty {
                        statusBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    reseniasListContent
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .refreshable {
                await viewModel.fetchResenias(userId: userId)
            }
        }
        .sheet(item: $reseniaToEdit) { resenia in
            EditReseniaSheet(
                resenia: resenia,
                isSaving: viewModel.isMutating
            ) { newRating, newComment in
                let success = await viewModel.updateResenia(
                    id: resenia.id,
                    userId: userId,
                    comentario: newComment,
                    rating: newRating
                )
                if success {
                    reseniaToEdit = nil
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
        .alert(
            "Eliminar reseña",
            isPresented: Binding(
                get: { reseniaToDelete != nil },
                set: { if !$0 { reseniaToDelete = nil } }
            ),
            presenting: reseniaToDelete
        ) { resenia in
            Button("Cancelar", role: .cancel) {
                reseniaToDelete = nil
            }
            Button("Eliminar", role: .destructive) {
                let targetId = resenia.id
                reseniaToDelete = nil
                Task {
                    await viewModel.deleteResenia(id: targetId, userId: userId)
                }
            }
        } message: { resenia in
            Text("¿Seguro que deseas eliminar tu reseña de \"\(resenia.tituloPelicula ?? "esta película")\"? Esta acción no se puede deshacer.")
        }
        .task {
            await viewModel.fetchResenias(userId: userId)
        }
    }

    // MARK: - Header Bar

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
                Text(viewModel.publicationsCountLabel)
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Mis Reseñas")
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

    // MARK: - Content

    @ViewBuilder
    private var reseniasListContent: some View {
        if viewModel.isLoading && viewModel.resenias.isEmpty {
            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { _ in
                    skeletonCard
                }
            }
        } else if let errorMessage = viewModel.errorMessage, viewModel.resenias.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.statusRed)

                Text("No se pudieron cargar tus reseñas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task {
                        await viewModel.fetchResenias(userId: userId)
                    }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if viewModel.resenias.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "star.bubble")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Color(hex: "#F5C518").opacity(0.85))

                Text("Aún no has escrito reseñas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Explora el catálogo y comparte tu calificación sobre las películas que has visto.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 56)
        } else {
            LazyVStack(spacing: 14) {
                ForEach(viewModel.resenias) { resenia in
                    MyReseniaCardView(
                        resenia: resenia,
                        onEdit: {
                            viewModel.clearMessages()
                            reseniaToEdit = resenia
                        },
                        onDelete: {
                            viewModel.clearMessages()
                            reseniaToDelete = resenia
                        }
                    )
                }
            }
        }
    }

    private var skeletonCard: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.surfaceElevated)
                .frame(width: 58, height: 84)

            VStack(alignment: .leading, spacing: 10) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 16)
                    .frame(maxWidth: 150)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 12)
                    .frame(maxWidth: 120)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Theme.surfaceElevated)
                    .frame(height: 32)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    private func statusBanner(message: String, color: Color, icon: String) -> some View {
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

// MARK: - User Review Card

private struct MyReseniaCardView: View {
    let resenia: Resenia
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            // Small Movie Poster
            AsyncImage(url: resenia.resolvedPosterURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    posterFallback(showSpinner: resenia.resolvedPosterURL != nil)
                case .failure:
                    posterFallback(showSpinner: false)
                @unknown default:
                    posterFallback(showSpinner: false)
                }
            }
            .frame(width: 58, height: 84)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(resenia.tituloPelicula ?? "Película #\(resenia.idPelicula)")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)

                        HStack(spacing: 8) {
                            HStack(spacing: 2.5) {
                                ForEach(1...5, id: \.self) { star in
                                    Image(systemName: star <= resenia.rating ? "star.fill" : "star")
                                        .font(.system(size: 12))
                                        .foregroundStyle(
                                            star <= resenia.rating
                                                ? Color(hex: "#F5C518")
                                                : Theme.textMuted.opacity(0.6)
                                        )
                                }
                            }

                            Text(resenia.formattedFecha)
                                .font(Theme.Typography.monoCaption)
                                .foregroundStyle(Theme.textMuted)
                        }
                    }

                    Spacer(minLength: 4)

                    // Edit & Delete Icons
                    HStack(spacing: 12) {
                        Button(action: onEdit) {
                            Image(systemName: "pencil")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 30, height: 30)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Editar reseña")

                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Theme.statusRed)
                                .frame(width: 30, height: 30)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Eliminar reseña")
                    }
                }

                Text(resenia.comentario)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(3.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )
        )
    }

    private func posterFallback(showSpinner: Bool) -> some View {
        ZStack {
            Color(hex: "#252528")
            if showSpinner {
                ProgressView()
                    .tint(Theme.textMuted)
            } else {
                Image(systemName: "film")
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.textMuted)
            }
        }
    }
}

// MARK: - Edit Review Sheet

private struct EditReseniaSheet: View {
    let resenia: Resenia
    let isSaving: Bool
    let onSave: (Int, String) async -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var rating: Int
    @State private var comentario: String

    init(
        resenia: Resenia,
        isSaving: Bool,
        onSave: @escaping (Int, String) async -> Void
    ) {
        self.resenia = resenia
        self.isSaving = isSaving
        self.onSave = onSave
        _rating = State(initialValue: resenia.rating)
        _comentario = State(initialValue: resenia.comentario)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PELÍCULA")
                            .font(Theme.Typography.sectionKicker)
                            .tracking(1.4)
                            .foregroundStyle(Theme.textMuted)

                        Text(resenia.tituloPelicula ?? "Película #\(resenia.idPelicula)")
                            .font(Theme.Typography.title)
                            .foregroundStyle(Theme.textPrimary)
                    }

                    // 1–5 Star Selector
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Calificación")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.textSecondary)

                        HStack(spacing: 12) {
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    withAnimation(.spring(response: 0.22, dampingFraction: 0.72)) {
                                        rating = star
                                    }
                                } label: {
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.system(size: 30))
                                        .foregroundStyle(star <= rating ? Color(hex: "#F5C518") : Theme.textMuted)
                                        .scaleEffect(star == rating ? 1.12 : 1.0)
                                }
                                .buttonStyle(.plain)
                            }

                            Spacer()

                            Text("\(rating)/5")
                                .font(Theme.Typography.monoBody)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    // Comment Editor
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Comentario")
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.textSecondary)

                        TextEditor(text: $comentario)
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textPrimary)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 110)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                    .fill(Theme.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                                            .stroke(Theme.surfaceBorder, lineWidth: 1)
                                    )
                            )
                    }

                    Button {
                        Task {
                            await onSave(rating, comentario)
                        }
                    } label: {
                        if isSaving {
                            HStack(spacing: 8) {
                                ProgressView().tint(.white)
                                Text("Guardando...")
                            }
                        } else {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .bold))
                                Text("Guardar cambios")
                            }
                        }
                    }
                    .buttonStyle(
                        CineClubPrimaryButtonStyle(
                            isDisabled: isSaving || comentario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )
                    )
                    .disabled(isSaving || comentario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Editar reseña")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
    }
}

#Preview {
    let vm = MisReseniasViewModel()
    vm.resenias = Resenia.previewSamples
    return MisReseniasView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
