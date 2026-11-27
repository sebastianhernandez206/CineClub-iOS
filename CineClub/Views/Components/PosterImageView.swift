//
//  PosterImageView.swift
//  CineClub
//

import SwiftUI
import UIKit

struct PosterImageView: View {
    let fileName: String?
    var title: String? = nil
    var iconSize: CGFloat = 22
    var showTitleInPlaceholder: Bool = false

    static let availableCatalogAssets: [String] = [
        "matrix_poster",
        "lotr_retorno",
        "shrek",
        "rec_2007",
        "rec_2_2009",
        "freddy_vs_jason",
        "scream_1996",
        "the_martian",
        "interstellar",
        "elysium",
        "blade_runner_2049",
        "demon_slayer_mugen",
        "naruto_the_last",
        "chihiro",
        "spiderverse",
        "a_few_good_men",
        "devils_advocate",
        "good_will_hunting",
        "saving_private_ryan"
    ]

    static func cleanAssetName(from raw: String?) -> String {
        guard let raw else { return "" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let fileComponent = (trimmed as NSString).lastPathComponent
        return (fileComponent as NSString)
            .deletingPathExtension
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func resolveAssetName(
        directFileName: String?,
        peliculaId: Int,
        tituloPelicula: String?,
        catalog: [Pelicula]
    ) -> String {
        let directClean = cleanAssetName(from: directFileName)
        if !directClean.isEmpty && UIImage(named: directClean) != nil {
            return directClean
        }

        if peliculaId > 0,
           let matchedById = catalog.first(where: { $0.id == peliculaId }),
           !matchedById.nombreAsset.isEmpty {
            return matchedById.nombreAsset
        }

        if let titulo = tituloPelicula?.trimmingCharacters(in: .whitespacesAndNewlines),
           !titulo.isEmpty {
            let normalizedQuery = titulo.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            if let matchedByTitle = catalog.first(where: {
                $0.titulo
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current) == normalizedQuery
            }), !matchedByTitle.nombreAsset.isEmpty {
                return matchedByTitle.nombreAsset
            }
        }

        return directClean
    }

    private var cleanName: String {
        Self.cleanAssetName(from: fileName)
    }

    private var assetExists: Bool {
        !cleanName.isEmpty && UIImage(named: cleanName) != nil
    }

    var body: some View {
        Color(hex: "#18181B")
            .overlay {
                if assetExists {
                    Image(cleanName)
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholderView
                }
            }
            .clipped()
    }

    private var placeholderView: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#252529"), Color(hex: "#18181B"), Color(hex: "#131315")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 8) {
                Image(systemName: "film")
                    .font(.system(size: iconSize, weight: .light))
                    .foregroundStyle(Theme.textMuted.opacity(0.7))

                if showTitleInPlaceholder, let title, !title.isEmpty {
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 10)
                }
            }
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        PosterImageView(fileName: "blade_runner_2049.jpg", title: "Blade Runner 2049", iconSize: 28, showTitleInPlaceholder: true)
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .frame(width: 140)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

        PosterImageView(fileName: "inexistente.jpg", title: "Sin portada", iconSize: 22, showTitleInPlaceholder: true)
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .frame(width: 140)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
    .padding(24)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
