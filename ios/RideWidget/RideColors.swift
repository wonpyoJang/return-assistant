import SwiftUI

/// 앱의 lib/design/tokens/colors.dart와 같은 색. 다르면 시험이 막는다.
extension Color {
  static let surface = Color(hex: 0xFFFFFF)
  static let surfaceDark = Color(hex: 0x1B1B1B)
  static let onSurface = Color(hex: 0x1B1B1B)
  static let onSurfaceDark = Color(hex: 0xE2E2E2)
  static let onSurfaceQuiet = Color(hex: 0x6B6F76)
  static let onSurfaceQuietDark = Color(hex: 0xC6C6C6)
  static let info = Color(hex: 0x2F55D4)
  static let infoDark = Color(hex: 0x9DB2FF)
  static let infoGround = Color(hex: 0xECEFFE)
  static let infoGroundDark = Color(hex: 0x1E2A52)
  static let warning = Color(hex: 0xFFC107)
  static let onWarning = Color(hex: 0x151618)

  private init(hex: UInt32) {
    self.init(
      red: Double(hex >> 16 & 0xFF) / 255,
      green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}
