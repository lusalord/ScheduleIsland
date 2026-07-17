import SwiftUI

public enum BlockColorPalette {
    public static let tokens: [String] = [
        "crimson", "gold", "olive", "sky", "indigo", "violet", "orange", "teal"
    ]

    public static func color(for token: String) -> Color {
        switch token {
        case "crimson": return Color(red: 0.72, green: 0.18, blue: 0.22)
        case "gold": return Color(red: 0.92, green: 0.72, blue: 0.18)
        case "olive": return Color(red: 0.45, green: 0.55, blue: 0.22)
        case "sky": return Color(red: 0.35, green: 0.62, blue: 0.85)
        case "indigo": return Color(red: 0.22, green: 0.32, blue: 0.72)
        case "violet": return Color(red: 0.45, green: 0.28, blue: 0.72)
        case "orange": return Color(red: 0.92, green: 0.48, blue: 0.18)
        case "teal": return Color(red: 0.15, green: 0.42, blue: 0.45)
        default: return Color.gray
        }
    }

    public static func token(at index: Int) -> String {
        tokens[index % tokens.count]
    }
}
