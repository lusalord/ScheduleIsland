import Foundation

public enum TimeFormatters {
    public static let islandTime: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "h:mma"
        return f
    }()

    public static let shortKorean: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "HH:mm"
        return f
    }()

    public static func islandLabel(hour: Int, minute: Int, on day: Date = Date()) -> String {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: day)
        comps.hour = hour
        comps.minute = minute
        guard let date = Calendar.current.date(from: comps) else { return "--:--" }
        return islandTime.string(from: date).replacingOccurrences(of: " ", with: "")
    }

    public static func compactTitle(_ title: String, maxChars: Int = 4) -> String {
        if title.count <= maxChars { return title }
        return String(title.prefix(maxChars))
    }
}
