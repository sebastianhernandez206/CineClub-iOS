//
//  AdminReseniasView.swift
//  CineClub
//

import SwiftUI

struct AdminReseniasView: View {
    @ObservedObject var viewModel: AdminReseniasViewModel
    @AppStorage("userId") private var idEmpleado: Int = 0

    let userName: String
    let onOpenDrawer: () -> Void
    let onTapProfile: () -> Void

    @State private var reseniaToDelete: Resenia?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    headerBar
                    searchBar

                    if let success = viewModel.successMessage {
                        feedbackBanner(message: success, color: Theme.statusGreen, icon: "checkmark.circle.fill")
                    }

                    if let error = viewModel.errorMessage, !viewModel.resenias.isEmpty {
                        feedbackBanner(message: error, color: Theme.statusRed, icon: "exclamationmark.circle.fill")
                    }

                    reviewsContent
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .refreshable {
                await viewModel.fetchResenias()
            }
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
                    _ = await viewModel.deleteResenia(id: targetId, idEmpleado: idEmpleado)
                }
            }
        } message: { resenia in
            Text("¿Deseas eliminar la reseña de \"\(viewModel.authorName(for: resenia))\" sobre \"\(viewModel.movieTitle(for: resenia))\" por moderación?")
        }
        .task {
            await viewModel.fetchResenias()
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
                Text(viewModel.countLabel)
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Reseñas")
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

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.textMuted)

            TextField(
                "",
                text: $viewModel.searchText,
                prompt: Text("Buscar por película, usuario o texto").foregroundStyle(Theme.textMuted)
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
    }

    // MARK: - Moderation List

    @ViewBuilder
    private var reviewsContent: some View {
        let items = viewModel.filteredResenias

        if viewModel.isLoading && items.isEmpty {
            VStack(spacing: 14) {
                ForEach(0..<3, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Theme.surface)
                        .frame(height: 120)
                }
            }
        } else if let errorMessage = viewModel.errorMessage, items.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.statusRed)

                Text("Error al cargar reseñas")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text(errorMessage)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Reintentar") {
                    Task { await viewModel.fetchResenias() }
                }
                .buttonStyle(CineClubPrimaryButtonStyle())
                .frame(maxWidth: 200)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 48)
        } else if items.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "star.bubble")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Theme.textMuted)

                Text("Sin reseñas para moderar")
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.textPrimary)

                Text("Las reseñas publicadas por los miembros aparecerán aquí.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 52)
        } else {
            LazyVStack(spacing: 14) {
                ForEach(items) { resenia in
                    moderationCard(resenia)
                }
            }
        }
    }

    private func moderationCard(_ resenia: Resenia) -> some View {
        HStack(alignment: .top, spacing: 14) {
            // Movie Poster
            PosterImageView(fileName: viewModel.posterAssetName(for: resenia), iconSize: 16)
                .frame(width: 54, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Theme.surfaceBorder, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.movieTitle(for: resenia))
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)

                        Text("Por \(viewModel.authorName(for: resenia))")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Theme.textMuted)
                            .lineLimit(1)

                        HStack(spacing: 8) {
                            HStack(spacing: 2) {
                                ForEach(1...5, id: \.self) { star in
                                    Image(systemName: star <= resenia.rating ? "star.fill" : "star")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(
                                            star <= resenia.rating
                                                ? Color(hex: "#F5C518")
                                                : Theme.textMuted.opacity(0.55)
                                        )
                                }
                            }

                            Text(resenia.formattedFecha)
                                .font(Theme.Typography.monoCaption)
                                .foregroundStyle(Theme.textMuted)
                        }
                    }

                    Spacer(minLength: 4)

                    Button {
                        viewModel.clearMessages()
                        reseniaToDelete = resenia
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.statusRed)
                            .frame(width: 34, height: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(hex: "#281416"))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(Theme.statusRed.opacity(0.28), lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Eliminar reseña")
                }

                Text(resenia.comentario)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hex: "#19191B"))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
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
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

#Preview {
    let vm = AdminReseniasViewModel()
    vm.resenias = Resenia.previewSamples
    return AdminReseniasView(
        viewModel: vm,
        userName: "Laura Mendoza",
        onOpenDrawer: {},
        onTapProfile: {}
    )
    .preferredColorScheme(.dark)
}
