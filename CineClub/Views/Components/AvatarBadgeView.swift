//
//  AvatarBadgeView.swift
//  CineClub
//

import SwiftUI

struct AvatarBadgeView: View {
    let fullName: String
    var size: CGFloat = 44

    private var initials: String {
        let parts = fullName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })

        if parts.count >= 2,
           let first = parts.first?.first,
           let second = parts.dropFirst().first?.first {
            return "\(first)\(second)".uppercased()
        } else if let firstWord = parts.first, !firstWord.isEmpty {
            return String(firstWord.prefix(2)).uppercased()
        } else {
            return "CC"
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.accentRed, Theme.accentRedDark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
                .shadow(color: Theme.accentRed.opacity(0.28), radius: 8, x: 0, y: 3)

            Text(initials)
                .font(.system(size: size * 0.36, weight: .bold, design: .default))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Avatar de \(fullName.isEmpty ? "usuario" : fullName)")
    }
}

#Preview {
    HStack(spacing: 16) {
        AvatarBadgeView(fullName: "Luis Mendoza")
        AvatarBadgeView(fullName: "Sebastián", size: 52)
        AvatarBadgeView(fullName: "", size: 40)
    }
    .padding(32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
