//
//  MoviePosterView.swift
//  CineClub
//

import SwiftUI
import UIKit

struct MoviePosterView: View {
    let source: String?
    var title: String? = nil
    var iconSize: CGFloat = 22
    var showTitleInPlaceholder: Bool = false

    private var trimmedSource: String? {
        guard let source else { return nil }
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var remoteURL: URL? {
        guard let trimmed = trimmedSource,
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              (scheme == "http" || scheme == "https"),
              url.host != nil else {
            return nil
        }
        return url
    }

    private var localAssetImage: UIImage? {
        guard remoteURL == nil, let trimmed = trimmedSource else { return nil }
        let nameWithoutExtension = (trimmed as NSString).deletingPathExtension
        if !nameWithoutExtension.isEmpty, let img = UIImage(named: nameWithoutExtension) {
            return img
        }
        return UIImage(named: trimmed)
    }

    var body: some View {
        if let url = remoteURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    placeholderView(showSpinner: true)
                case .failure:
                    placeholderView(showSpinner: false)
                @unknown default:
                    placeholderView(showSpinner: false)
                }
            }
        } else if let localImage = localAssetImage {
            Image(uiImage: localImage)
                .resizable()
                .scaledToFill()
        } else {
            placeholderView(showSpinner: false)
        }
    }

    private func placeholderView(showSpinner: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#252529"), Color(hex: "#18181B"), Color(hex: "#131315")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if showSpinner {
                ProgressView()
                    .tint(Theme.textMuted)
            } else {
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
}

#Preview {
    HStack(spacing: 16) {
        MoviePosterView(source: "blade_runner_2049.jpg", title: "Blade Runner 2049", iconSize: 28, showTitleInPlaceholder: true)
            .frame(width: 140, height: 210)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

        MoviePosterView(source: nil, iconSize: 18)
            .frame(width: 60, height: 88)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
    .padding(24)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
