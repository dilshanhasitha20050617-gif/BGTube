import SwiftUI

/// Premium obsidian card styling with hairline border highlight.
struct ObsidianCardModifier: ViewModifier {
    var cornerRadius: CGFloat = AppTheme.cornerRadiusXL
    var padding: CGFloat = 16
    var borderColor: Color? = nil

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        borderColor.map { AnyShapeStyle($0) } ?? AnyShapeStyle(AppTheme.cardHighlightBorder),
                        lineWidth: 1
                    )
            )
    }
}

/// Primary rounded button style with subtle purple glow and press spring.
struct PurplePrimaryButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.white.opacity(isDisabled ? 0.55 : 1.0))
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        isDisabled
                            ? AnyShapeStyle(AppTheme.surfaceElevated)
                            : AnyShapeStyle(AppTheme.heroButtonGradient)
                    )
            )
            .shadow(
                color: isDisabled ? .clear : AppTheme.accentPrimary.opacity(configuration.isPressed ? 0.25 : 0.42),
                radius: configuration.isPressed ? 6 : 14,
                x: 0,
                y: configuration.isPressed ? 2 : 6
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(AppTheme.snappySpring, value: configuration.isPressed)
    }
}

/// Secondary obsidian pill button style.
struct ObsidianSecondaryButtonStyle: ButtonStyle {
    var isActive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(isActive ? AppTheme.accentBright : AppTheme.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? AppTheme.accentSubtle : AppTheme.surfaceElevated)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(
                        isActive ? AppTheme.accentPrimary.opacity(0.45) : AppTheme.borderSubtle,
                        lineWidth: 1
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(AppTheme.snappySpring, value: configuration.isPressed)
    }
}

/// Circular transport button style used for skip and mute controls.
struct CircularControlButtonStyle: ButtonStyle {
    var diameter: CGFloat = 52
    var isHighlighted: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: diameter, height: diameter)
            .background(
                Circle()
                    .fill(isHighlighted ? AppTheme.accentSubtle : AppTheme.surfaceElevated)
            )
            .overlay(
                Circle()
                    .strokeBorder(
                        isHighlighted ? AppTheme.accentPrimary.opacity(0.5) : AppTheme.borderSubtle,
                        lineWidth: 1
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(AppTheme.snappySpring, value: configuration.isPressed)
    }
}

extension View {
    func obsidianCard(
        cornerRadius: CGFloat = AppTheme.cornerRadiusXL,
        padding: CGFloat = 16,
        borderColor: Color? = nil
    ) -> some View {
        modifier(ObsidianCardModifier(cornerRadius: cornerRadius, padding: padding, borderColor: borderColor))
    }
}
