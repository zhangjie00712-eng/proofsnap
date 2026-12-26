import Foundation

public struct WatermarkConfig: Codable, Hashable, Sendable {
    public var showTimestamp: Bool
    public var showLocation: Bool
    public var showBeforeAfterBadge: Bool
    public var dateFormatStyle: String
    public var use24HourClock: Bool

    public init(
        showTimestamp: Bool = true,
        showLocation: Bool = true,
        showBeforeAfterBadge: Bool = true,
        dateFormatStyle: String = "yyyy-MM-dd",
        use24HourClock: Bool = true
    ) {
        self.showTimestamp = showTimestamp
        self.showLocation = showLocation
        self.showBeforeAfterBadge = showBeforeAfterBadge
        self.dateFormatStyle = dateFormatStyle
        self.use24HourClock = use24HourClock
    }

    public func formattedTimestamp(for date: Date, locale: Locale = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        let timePattern = use24HourClock ? "HH:mm" : "h:mm a"
        formatter.dateFormat = "\(dateFormatStyle) \(timePattern)"
        return formatter.string(from: date)
    }
}

public enum SocialAspectRatio: String, Codable, CaseIterable, Identifiable, Sendable {
    case square4x5
    case vertical9x16

    public var id: String { rawValue }

    public var pixelWidth: Int {
        1080
    }

    public var pixelHeight: Int {
        switch self {
        case .square4x5: return 1350
        case .vertical9x16: return 1920
        }
    }

    public var localizationKey: String {
        switch self {
        case .square4x5: return "social.aspect.4x5"
        case .vertical9x16: return "social.aspect.9x16"
        }
    }
}

public enum SocialLayoutStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case sideBySide
    case topBottom

    public var id: String { rawValue }

    public var localizationKey: String {
        switch self {
        case .sideBySide: return "social.layout.sideBySide"
        case .topBottom: return "social.layout.topBottom"
        }
    }
}
