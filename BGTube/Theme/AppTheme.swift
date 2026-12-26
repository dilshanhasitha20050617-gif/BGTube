import SwiftUI

/// Design tokens for BG Tube's OLED dark black and purple aesthetic.
enum AppTheme {
    // MARK: - Core Surfaces (tuned for iPhone 12 Super Retina XDR OLED)
    static let background = Color(red: 0.012, green: 0.012, blue: 0.020)       // #030305
    static let surface = Color(red: 0.055, green: 0.055, blue: 0.078)          // #0E0E14
    static let surfaceElevated = Color(red: 0.090, green: 0.086, blue: 0.125)  // #171620
    static let inputSurface = Color(red: 0.035, green: 0.035, blue: 0.051)     // #09090D

    // MARK: - Purple Accents
    static let accentPrimary = Color(red: 0.659, green: 0.333, blue: 0.969)    // #A855F7
    static let accentDeep = Color(red: 0.486, green: 0.227, blue: 0.929)       // #7C3AED
    static let accentBright = Color(red: 0.753, green: 0.518, blue: 0.988)     // #C084FC
    static let accentSubtle = accentPrimary.opacity(0.14)

    // MARK: - Text
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.66)
    static let textTertiary = Color.white.opacity(0.42)

    // MARK: - Semantic
    static let success = Color(red: 0.290, green: 0.871, blue: 0.502)          // #4ADE80
    static let warning = Color(red: 0.984, green: 0.749, blue: 0.141)          // #FBBF24
    static let danger = Color(red: 0.973, green: 0.443, blue: 0.443)           // #F87171

    // MARK: - Borders & Dividers
    static let borderSubtle = Color.white.opacity(0.08)
    static let borderFocused = accentPrimary.opacity(0.65)

    // MARK: - Gradients
    static let accentGradient = LinearGradient(
        colors: [accentDeep, accentPrimary, accentBright],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let heroButtonGradient = LinearGradient(
        colors: [accentDeep, accentPrimary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardHighlightBorder = LinearGradient(
        colors: [Color.white.opacity(0.14), Color.white.opacity(0.04)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Radii & Spacing
    static let cornerRadiusXL: CGFloat = 24
    static let cornerRadiusLG: CGFloat = 20
    static let cornerRadiusMD: CGFloat = 14
    static let cornerRadiusSM: CGFloat = 10
    static let horizontalPadding: CGFloat = 18

    // MARK: - Animations
    static let smoothSpring = Animation.spring(response: 0.36, dampingFraction: 0.82)
    static let snappySpring = Animation.spring(response: 0.24, dampingFraction: 0.76)
}
