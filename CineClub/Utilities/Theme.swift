//
//  Theme.swift
//  CineClub
//

import SwiftUI

// MARK: - Color Hex Initializer

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    static let cineBackground = Theme.background
    static let cineSurface = Theme.surface
    static let cineSurfaceBorder = Theme.surfaceBorder
    static let cineAccentRed = Theme.accentRed
    static let cineStatusGreen = Theme.statusGreen
    static let cineStatusRed = Theme.statusRed
}

// MARK: - Design System

enum Theme {
    // MARK: Colors
    static let background = Color(hex: "#121212")
    static let surface = Color(hex: "#1E1E1E")
    static let surfaceElevated = Color(hex: "#262626")
    static let surfaceBorder = Color.white.opacity(0.08)
    static let accentRed = Color(hex: "#E50914")
    static let accentRedDark = Color(hex: "#7F050B")
    static let statusGreen = Color(hex: "#30D158")
    static let statusRed = Color(hex: "#FF5A5F")

    static let textPrimary = Color.white
    static let textSecondary = Color(hex: "#A1A1AA")
    static let textMuted = Color(hex: "#71717A")

    // MARK: Layout Constants
    enum Radius {
        static let small: CGFloat = 10
        static let medium: CGFloat = 14
        static let large: CGFloat = 18
        static let pill: CGFloat = 999
    }

    // MARK: Typography (SF Pro + SF Mono)
    enum Typography {
        static let display = Font.system(size: 28, weight: .bold, design: .default)
        static let title = Font.system(size: 22, weight: .bold, design: .default)
        static let headline = Font.system(size: 17, weight: .semibold, design: .default)
        static let body = Font.system(size: 15, weight: .regular, design: .default)
        static let caption = Font.system(size: 12, weight: .medium, design: .default)
        static let sectionKicker = Font.system(size: 11, weight: .semibold, design: .default)

        // SF Mono for dates, folios, and MXN prices
        static let monoLarge = Font.system(size: 18, weight: .semibold, design: .default).monospaced()
        static let monoBody = Font.system(size: 14, weight: .medium, design: .default).monospaced()
        static let monoCaption = Font.system(size: 12, weight: .medium, design: .default).monospaced()
    }

    // MARK: Formatters
    static func formatMXN(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "MXN"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        let formatted = formatter.string(from: NSNumber(value: amount)) ?? String(format: "$%.2f", amount)
        return "\(formatted) MXN"
    }
}

// MARK: - Reusable Button Styles & View Modifiers

struct CineClubPrimaryButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                    .fill(isDisabled ? Theme.accentRed.opacity(0.45) : Theme.accentRed)
            )
            .shadow(
                color: isDisabled ? .clear : Theme.accentRed.opacity(configuration.isPressed ? 0.2 : 0.38),
                radius: configuration.isPressed ? 6 : 14,
                x: 0,
                y: 6
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct StatusBadgeView: View {
    enum Variant {
        case available
        case unavailable

        var color: Color {
            switch self {
            case .available: return Theme.statusGreen
            case .unavailable: return Theme.statusRed
            }
        }
    }

    let text: String
    let variant: Variant

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(variant.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(variant.color.opacity(0.16))
                    .overlay(
                        Capsule()
                            .stroke(variant.color.opacity(0.28), lineWidth: 0.8)
                    )
            )
    }
}

extension View {
    func cineClubDarkMode() -> some View {
        self.preferredColorScheme(.dark)
    }
}
