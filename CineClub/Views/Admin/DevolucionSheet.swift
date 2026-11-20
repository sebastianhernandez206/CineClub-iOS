//
//  DevolucionSheet.swift
//  CineClub
//

import SwiftUI

struct DevolucionSheet: View {
    let initialRenta: Renta
    @ObservedObject var viewModel: AdminRentasViewModel
    var onCompleted: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var detailedRenta: Renta?
    @State private var isLoadingDetail: Bool = false

    private var renta: Renta {
        detailedRenta ?? initialRenta
    }

    private var hasDelay: Bool {
        renta.isEffectivelyOverdue || renta.overdueDaysCount > 0 || (renta.multa ?? 0) > 0
    }

    var body: some View {
        ZStack {
            Color(hex: "#161618").ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                headerBar
                movieSummaryCard

                if isLoadingDetail {
                    HStack(spacing: 10) {
                        ProgressView().tint(Theme.accentRed)
                        Text("Calculando recargo...")
                            .font(Theme.Typography.body)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                } else if hasDelay {
                    lateFeeCard
                }

                externalPaymentWarningBox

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

                Spacer(minLength: 4)

                // Confirm Return CTA
                Button {
                    Task {
                        let success = await viewModel.registrarDevolucion(id: renta.id)
                        if success {
                            onCompleted?()
                            dismiss()
                        }
                    }
                } label: {
                    if viewModel.isSubmitting {
                        HStack(spacing: 10) {
                            ProgressView().tint(.white)
                            Text("Registrando devolución...")
                        }
                    } else {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 16, weight: .bold))
                            Text("Confirmar devolución")
                        }
                    }
                }
                .buttonStyle(CineClubPrimaryButtonStyle(isDisabled: viewModel.isSubmitting))
                .disabled(viewModel.isSubmitting)
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(.dark)
        .task(id: initialRenta.id) {
            viewModel.clearMessages()
            isLoadingDetail = true
            detailedRenta = await viewModel.fetchRentaDetail(id: initialRenta.id)
            isLoadingDetail = false
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("CINECLUB")
                    .font(Theme.Typography.sectionKicker)
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted)

                Text("Registrar devolución")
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
            .accessibilityLabel("Cerrar devolución")
        }
    }

    // MARK: - Movie Summary Card

    private var movieSummaryCard: some View {
        HStack(spacing: 14) {
            AsyncImage(url: viewModel.resolvedPosterURL(for: renta)) { phase in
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
            .frame(width: 62, height: 90)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.surfaceBorder, lineWidth: 1)
            )

            VStack(alignment: .leading, spacing: 7) {
                Text(viewModel.peliculaTitle(for: renta))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)

                Text("\(viewModel.clienteName(for: renta)) · #\(renta.displayFolio)")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Theme.textMuted)
                    .lineLimit(1)

                AdminRentaStatusPill(estado: renta.isEffectivelyOverdue ? .vencida : renta.estado)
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
    }

    // MARK: - Late Fee Red Box

    private var lateFeeCard: some View {
        let days = renta.overdueDaysCount
        let label = days > 0
            ? (days == 1 ? "1 día de retraso" : "\(days) días de retraso")
            : "Retraso registrado"

        return HStack {
            Text(label)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            Spacer()

            Text(Theme.formatMXN(renta.estimatedLateFee))
                .font(Theme.Typography.monoLarge)
                .foregroundStyle(Theme.statusRed)
        }
        .padding(.horizontal, 18)
        .frame(height: 58)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "#281416"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.statusRed.opacity(0.30), lineWidth: 1)
                )
        )
    }

    // MARK: - Amber Warning Box

    private var externalPaymentWarningBox: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color(hex: "#EAB308"))
                .padding(.top, 1)

            Text("Solo se registra fecha de entrega; el cobro es externo.")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(hex: "#E7C85B"))
                .lineSpacing(3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "#262112"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(hex: "#EAB308").opacity(0.24), lineWidth: 1)
                )
        )
    }
}

// MARK: - Shared Admin Rental Status Pill

struct AdminRentaStatusPill: View {
    let estado: RentaEstado

    var body: some View {
        Text(estado.badgeTitle)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(backgroundColor)
                    .overlay(
                        Capsule()
                            .stroke(foregroundColor.opacity(0.24), lineWidth: 0.8)
                    )
            )
    }

    private var foregroundColor: Color {
        switch estado {
        case .activa: return Theme.statusGreen
        case .vencida: return Theme.statusRed
        case .devuelta: return Theme.textSecondary
        }
    }

    private var backgroundColor: Color {
        switch estado {
        case .activa: return Color(hex: "#102E1D")
        case .vencida: return Color(hex: "#321315")
        case .devuelta: return Color(hex: "#27272A")
        }
    }
}

#Preview {
    DevolucionSheet(
        initialRenta: Renta.previewSamples[0],
        viewModel: AdminRentasViewModel()
    )
}
