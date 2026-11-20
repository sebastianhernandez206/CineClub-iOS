//
//  CineClubInputField.swift
//  CineClub
//

import SwiftUI

struct CineClubInputField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var autocapitalization: TextInputAutocapitalization = .never

    @State private var isPasswordVisible: Bool = false
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isFocused ? Theme.accentRed : Theme.textMuted)
                .frame(width: 22)

            Group {
                if isSecure && !isPasswordVisible {
                    SecureField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
                    )
                } else {
                    TextField(
                        "",
                        text: $text,
                        prompt: Text(placeholder).foregroundStyle(Theme.textMuted)
                    )
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(autocapitalization)
                    .autocorrectionDisabled()
                }
            }
            .textContentType(textContentType)
            .font(Theme.Typography.body)
            .foregroundStyle(Theme.textPrimary)
            .focused($isFocused)

            if isSecure {
                Button {
                    isPasswordVisible.toggle()
                } label: {
                    Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.textMuted)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPasswordVisible ? "Ocultar contraseña" : "Mostrar contraseña")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.medium, style: .continuous)
                .stroke(
                    isFocused ? Theme.accentRed.opacity(0.65) : Theme.surfaceBorder,
                    lineWidth: isFocused ? 1.2 : 1
                )
        )
        .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}

#Preview {
    VStack(spacing: 16) {
        CineClubInputField(
            icon: "envelope",
            placeholder: "Correo electrónico",
            text: .constant(""),
            keyboardType: .emailAddress
        )
        CineClubInputField(
            icon: "lock",
            placeholder: "Contraseña",
            text: .constant("secret123"),
            isSecure: true
        )
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
