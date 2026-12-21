import UIKit

/// System colors resolved for one theme, for Flutter content next to native views.
@MainActor
func resolveWireColors(_ theme: WireThemeContext) -> WireColors {
  let style: UIUserInterfaceStyle =
    switch theme.brightnessOverride {
    case .dark: .dark
    case .light: .light
    case .system: UIScreen.main.traitCollection.userInterfaceStyle
    }
  let traits = UITraitCollection(userInterfaceStyle: style)

  func argb(_ color: UIColor, alpha: CGFloat? = nil) -> Int64 {
    var (red, green, blue, opacity): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
    color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &opacity)
    return [alpha ?? opacity, red, green, blue].reduce(0) { result, channel in
      result << 8 | Int64((min(max(channel, 0), 1) * 255).rounded())
    }
  }

  let accent = theme.accentColorArgb ?? argb(.systemBlue)
  return WireColors(
    accent: accent,
    onAccent: 0xFFFF_FFFF,
    accentContainer: accent & 0x00FF_FFFF | 0x2900_0000,
    onAccentContainer: accent,
    background: argb(.systemBackground),
    groupedBackground: argb(.systemGroupedBackground),
    surface: argb(.secondarySystemGroupedBackground),
    surfaceVariant: argb(.systemGray5),
    label: argb(.label),
    secondaryLabel: argb(.secondaryLabel),
    separator: argb(.separator),
    error: argb(.systemRed)
  )
}
