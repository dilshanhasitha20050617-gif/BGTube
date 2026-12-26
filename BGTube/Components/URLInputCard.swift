import SwiftUI

/// YouTube URL input field with live validation, Paste button, Clear button, and Load action.
struct URLInputCard: View {
    @Binding var urlInput: String
    let validationState: URLValidationState
    let pasteNotice: String?
    var isInputFocused: FocusState<Bool>.Binding
    let onPaste: () -> Void
    let onClear: () -> Void
    let onLoad: () -> Void

    private var fieldBorderColor: Color {
        if isInputFocused.wrappedValue {
            return AppTheme.borderFocused
        }
        switch validationState {
        case .valid:
            return AppTheme.success.opacity(0.45)
        case .invalid:
            return AppTheme.danger.opacity(0.55)
        case .empty:
            return AppTheme.borderSubtle
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("YouTube URL", systemImage: "link")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.textSecondary)

                Spacer()

                if case .valid = validationState {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption2)
                        Text("Valid link")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundColor(AppTheme.success)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
                }
            }

            // Input Field Container
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(isInputFocused.wrappedValue ? AppTheme.accentBright : AppTheme.textTertiary)

                TextField(
                    "",
                    text: $urlInput,
                    prompt: Text("Paste youtube.com or youtu.be link")
                        .foregroundColor(AppTheme.textTertiary)
                )
                .font(.subheadline)
                .foregroundColor(AppTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.URL)
                .submitLabel(.go)
                .focused(isInputFocused)
                .onSubmit {
                    if validationState.isValid {
                        isInputFocused.wrappedValue = false
                        onLoad()
                    }
                }
                .accessibilityLabel("YouTube video URL")

                if !urlInput.isEmpty {
                    Button(action: onClear) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(AppTheme.textTertiary)
                    }
                    .accessibilityLabel("Clear URL")
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMD, style: .continuous)
                    .fill(AppTheme.inputSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMD, style: .continuous)
                    .strokeBorder(fieldBorderColor, lineWidth: isInputFocused.wrappedValue ? 1.4 : 1)
            )

            // Action Buttons Row
            HStack(spacing: 10) {
                Button(action: {
                    onPaste()
                    isInputFocused.wrappedValue = false
                }) {
                    Label("Paste", systemImage: "doc.on.clipboard")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ObsidianSecondaryButtonStyle(isActive: false))
                .accessibilityLabel("Paste YouTube URL from clipboard")

                Button(action: {
                    isInputFocused.wrappedValue = false
                    onLoad()
                }) {
                    Label("Load Video", systemImage: "play.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PurplePrimaryButtonStyle(isDisabled: !validationState.isValid))
                .disabled(!validationState.isValid)
                .accessibilityLabel("Load YouTube video preview")
            }

            // Validation / Clipboard Notice
            if let errorMessage = validationState.errorMessage {
                feedbackBanner(icon: "exclamationmark.triangle.fill", text: errorMessage, color: AppTheme.danger)
            } else if let pasteNotice {
                let isPositive = validationState.isValid
                feedbackBanner(
                    icon: isPositive ? "sparkles" : "info.circle.fill",
                    text: pasteNotice,
                    color: isPositive ? AppTheme.accentBright : AppTheme.warning
                )
            }
        }
        .obsidianCard(cornerRadius: AppTheme.cornerRadiusXL, padding: 16)
        .animation(AppTheme.smoothSpring, value: validationState)
        .animation(AppTheme.smoothSpring, value: pasteNotice)
        .animation(AppTheme.snappySpring, value: isInputFocused.wrappedValue)
    }

    @ViewBuilder
    private func feedbackBanner(icon: String, text: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundColor(color)
                .padding(.top, 1)

            Text(text)
                .font(.caption)
                .foregroundColor(color.opacity(0.95))
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSM, style: .continuous)
                .fill(color.opacity(0.11))
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}
