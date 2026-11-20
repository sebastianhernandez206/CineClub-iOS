//
//  CineClubLogoView.swift
//  CineClub
//

import SwiftUI

struct CineClubLogoView: View {
    enum Size {
        case compact
        case regular
        case large

        var iconDimension: CGFloat {
            switch self {
            case .compact: return 38
            case .regular: return 46
            case .large: return 64
            }
        }

        var iconCornerRadius: CGFloat {
            switch self {
            case .compact: return 11
            case .regular: return 13
            case .large: return 18
            }
        }

        var symbolSize: CGFloat {
            switch self {
            case .compact: return 18
            case .regular: return 22
            case .large: return 30
            }
        }

        var fontSize: CGFloat {
            switch self {
            case .compact: return 22
            case .regular: return 26
            case .large: return 34
            }
        }

        var spacing: CGFloat {
            switch self {
            case .compact: return 10
            case .regular: return 12
            case .large: return 14
            }
        }
    }

    var size: Size = .regular
    var verticalLayout: Bool = false

    var body: some View {
        if verticalLayout {
            VStack(spacing: size.spacing) {
                logoIcon
                logoWordmark
            }
        } else {
            HStack(spacing: size.spacing) {
                logoIcon
                logoWordmark
            }
        }
    }

    private var logoIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size.iconCornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "#FF1722"), Theme.accentRed],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size.iconDimension, height: size.iconDimension)
                .shadow(color: Theme.accentRed.opacity(0.45), radius: 14, x: 0, y: 4)

            Image(systemName: "film")
                .font(.system(size: size.symbolSize, weight: .semibold))
                .foregroundStyle(.white)
        }
    }

    private var logoWordmark: some View {
        HStack(spacing: 0) {
            Text("Cine")
                .foregroundStyle(.white)
            Text("Club")
                .foregroundStyle(Theme.accentRed)
        }
        .font(.system(size: size.fontSize, weight: .heavy, design: .default))
        .tracking(-0.6)
    }
}

#Preview {
    VStack(spacing: 28) {
        CineClubLogoView(size: .compact)
        CineClubLogoView(size: .regular)
        CineClubLogoView(size: .large, verticalLayout: true)
    }
    .padding(32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
