import Foundation

public enum TradeCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case cleaning
    case detailing
    case landscaping
    case handyman
    case painting
    case hvac
    case other

    public var id: String { rawValue }

    public var sfSymbolName: String {
        switch self {
        case .cleaning: return "sparkles"
        case .detailing: return "car.fill"
        case .landscaping: return "leaf.fill"
        case .handyman: return "wrench.and.screwdriver.fill"
        case .painting: return "paintbrush.fill"
        case .hvac: return "wind"
        case .other: return "briefcase.fill"
        }
    }

    public var localizationKey: String {
        "trade.\(rawValue)"
    }

    public var defaultAreaTitles: [String] {
        switch self {
        case .cleaning:
            return ["Kitchen & Oven", "Master Bath", "Living Room", "Baseboards", "Window Tracks", "Fridge Interior"]
        case .detailing:
            return ["Driver Cabin", "Rear Seats", "Wheels & Tires", "Hood & Paint", "Engine Bay", "Trunk"]
        case .landscaping:
            return ["Front Patio", "Driveway", "Backyard Lawn", "Hedge Line", "Walkway", "Deck"]
        case .handyman:
            return ["Kitchen Sink", "Drywall Patch", "Door Frame", "Deck Railing", "Tile Grout", "Cabinet Hinge"]
        case .painting:
            return ["Living Room Wall", "Exterior Trim", "Front Door", "Ceiling", "Cabinet Doors", "Hallway"]
        case .hvac:
            return ["Outdoor Condenser", "Air Handler", "Supply Vent", "Filter Bay", "Ductwork", "Thermostat"]
        case .other:
            return ["Main Area", "Front Side", "Back Side", "Close-Up Detail"]
        }
    }

    public var defaultServicePresets: [ServicePreset] {
        switch self {
        case .cleaning:
            return [
                ServicePreset(title: "Kitchen Deep Clean", defaultPrice: 140, trade: .cleaning),
                ServicePreset(title: "Oven Interior Degrease", defaultPrice: 45, trade: .cleaning),
                ServicePreset(title: "Master Bath Scrub", defaultPrice: 95, trade: .cleaning),
                ServicePreset(title: "Fridge Cleanout", defaultPrice: 40, trade: .cleaning)
            ]
        case .detailing:
            return [
                ServicePreset(title: "Full Interior Detail", defaultPrice: 165, trade: .detailing),
                ServicePreset(title: "Exterior Wash & Wax", defaultPrice: 95, trade: .detailing),
                ServicePreset(title: "Pet Hair Removal", defaultPrice: 45, trade: .detailing),
                ServicePreset(title: "Headlight Restore", defaultPrice: 65, trade: .detailing)
            ]
        case .landscaping:
            return [
                ServicePreset(title: "Patio Pressure Wash", defaultPrice: 185, trade: .landscaping),
                ServicePreset(title: "Driveway Surface Clean", defaultPrice: 160, trade: .landscaping),
                ServicePreset(title: "Hedge Trim & Cleanup", defaultPrice: 120, trade: .landscaping),
                ServicePreset(title: "Debris Haul Away", defaultPrice: 55, trade: .landscaping)
            ]
        case .handyman:
            return [
                ServicePreset(title: "Service Call (1st hr)", defaultPrice: 95, trade: .handyman),
                ServicePreset(title: "Drywall Patch & Sand", defaultPrice: 135, trade: .handyman),
                ServicePreset(title: "Faucet Replacement", defaultPrice: 150, trade: .handyman),
                ServicePreset(title: "Caulk & Sealant", defaultPrice: 65, trade: .handyman)
            ]
        case .painting:
            return [
                ServicePreset(title: "Accent Wall (2 Coats)", defaultPrice: 240, trade: .painting),
                ServicePreset(title: "Door & Trim Paint", defaultPrice: 125, trade: .painting),
                ServicePreset(title: "Prep & Priming", defaultPrice: 90, trade: .painting),
                ServicePreset(title: "Materials & Supplies", defaultPrice: 55, trade: .painting)
            ]
        case .hvac:
            return [
                ServicePreset(title: "Coil Clean & Flush", defaultPrice: 145, trade: .hvac),
                ServicePreset(title: "Seasonal Tune-Up", defaultPrice: 110, trade: .hvac),
                ServicePreset(title: "Filter Replacement", defaultPrice: 35, trade: .hvac),
                ServicePreset(title: "Duct Inspection", defaultPrice: 85, trade: .hvac)
            ]
        case .other:
            return [
                ServicePreset(title: "Standard Service", defaultPrice: 120, trade: .other),
                ServicePreset(title: "Labor (Hourly)", defaultPrice: 75, trade: .other),
                ServicePreset(title: "Materials", defaultPrice: 40, trade: .other)
            ]
        }
    }
}

public struct ServicePreset: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var defaultPrice: Decimal
    public var trade: TradeCategory

    public init(
        id: UUID = UUID(),
        title: String,
        defaultPrice: Decimal,
        trade: TradeCategory = .other
    ) {
        self.id = id
        self.title = title
        self.defaultPrice = ExportFormatting.roundedCurrency(defaultPrice)
        self.trade = trade
    }
}

public enum JobStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case inProgress
    case completed
    case invoiced
    case paid

    public var id: String { rawValue }

    public var localizationKey: String {
        "status.\(rawValue)"
    }
}

public enum PhotoSide: String, Codable, CaseIterable, Sendable {
    case before
    case after
}

public enum AnnotationShape: String, Codable, CaseIterable, Sendable {
    case circle
    case arrow
}

public struct NormalizedPoint: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = min(max(x, 0.0), 1.0)
        self.y = min(max(y, 0.0), 1.0)
    }
}

public struct PhotoAnnotation: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var shape: AnnotationShape
    public var start: NormalizedPoint
    public var end: NormalizedPoint
    public var colorHex: String

    public init(
        id: UUID = UUID(),
        shape: AnnotationShape,
        start: NormalizedPoint,
        end: NormalizedPoint,
        colorHex: String = "#DC2626"
    ) {
        self.id = id
        self.shape = shape
        self.start = start
        self.end = end
        self.colorHex = colorHex
    }
}

public struct CapturedPhotoMeta: Codable, Hashable, Sendable {
    public var filename: String
    public var capturedAt: Date
    public var latitude: Double?
    public var longitude: Double?
    public var addressLabel: String?
    public var annotations: [PhotoAnnotation]

    public init(
        filename: String,
        capturedAt: Date = Date(),
        latitude: Double? = nil,
        longitude: Double? = nil,
        addressLabel: String? = nil,
        annotations: [PhotoAnnotation] = []
    ) {
        self.filename = filename
        self.capturedAt = capturedAt
        self.latitude = latitude
        self.longitude = longitude
        self.addressLabel = addressLabel
        self.annotations = annotations
    }
}

public struct PhotoPair: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var areaTitle: String
    public var note: String
    public var before: CapturedPhotoMeta?
    public var after: CapturedPhotoMeta?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        areaTitle: String,
        note: String = "",
        before: CapturedPhotoMeta? = nil,
        after: CapturedPhotoMeta? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.areaTitle = areaTitle
        self.note = note
        self.before = before
        self.after = after
        self.createdAt = createdAt
    }

    public var isComplete: Bool {
        before != nil && after != nil
    }
}

public struct InvoiceLineItem: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var quantity: Decimal
    public var unitPrice: Decimal

    public init(
        id: UUID = UUID(),
        title: String,
        quantity: Decimal = 1,
        unitPrice: Decimal = 0
    ) {
        self.id = id
        self.title = title
        self.quantity = quantity
        self.unitPrice = unitPrice
    }

    public var subtotal: Decimal {
        ExportFormatting.roundedCurrency(quantity * unitPrice)
    }
}

public struct Client: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var phone: String
    public var email: String
    public var address: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        phone: String = "",
        email: String = "",
        address: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.phone = phone
        self.email = email
        self.address = address
        self.createdAt = createdAt
    }
}

public struct BrandProfile: Codable, Hashable, Sendable {
    public static let brandAccentOptions: [(name: String, hex: String)] = [
        ("Safety Orange", "#EA580C"),
        ("Pro Navy", "#1D4ED8"),
        ("Field Forest", "#15803D"),
        ("Carbon Slate", "#0F172A"),
        ("Builder Crimson", "#B91C1C")
    ]

    public var companyName: String
    public var phone: String
    public var email: String
    public var socialHandle: String
    public var paymentInstructions: String
    public var googleReviewURL: String
    public var defaultTrade: TradeCategory
    public var brandAccentHex: String
    public var logoFilename: String?
    public var defaultCurrencyCode: String
    public var defaultTaxRatePercent: Decimal

    public init(
        companyName: String = "",
        phone: String = "",
        email: String = "",
        socialHandle: String = "",
        paymentInstructions: String = "",
        googleReviewURL: String = "",
        defaultTrade: TradeCategory = .cleaning,
        brandAccentHex: String = "#EA580C",
        logoFilename: String? = nil,
        defaultCurrencyCode: String = Locale.current.currency?.identifier ?? "USD",
        defaultTaxRatePercent: Decimal = 0
    ) {
        self.companyName = companyName
        self.phone = phone
        self.email = email
        self.socialHandle = socialHandle
        self.paymentInstructions = paymentInstructions
        self.googleReviewURL = googleReviewURL
        self.defaultTrade = defaultTrade
        self.brandAccentHex = brandAccentHex
        self.logoFilename = logoFilename
        self.defaultCurrencyCode = defaultCurrencyCode
        self.defaultTaxRatePercent = defaultTaxRatePercent
    }

    private enum CodingKeys: String, CodingKey {
        case companyName, phone, email, socialHandle, paymentInstructions
        case googleReviewURL, defaultTrade, brandAccentHex, logoFilename
        case defaultCurrencyCode, defaultTaxRatePercent
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.companyName = try c.decodeIfPresent(String.self, forKey: .companyName) ?? ""
        self.phone = try c.decodeIfPresent(String.self, forKey: .phone) ?? ""
        self.email = try c.decodeIfPresent(String.self, forKey: .email) ?? ""
        self.socialHandle = try c.decodeIfPresent(String.self, forKey: .socialHandle) ?? ""
        self.paymentInstructions = try c.decodeIfPresent(String.self, forKey: .paymentInstructions) ?? ""
        self.googleReviewURL = try c.decodeIfPresent(String.self, forKey: .googleReviewURL) ?? ""
        self.defaultTrade = try c.decodeIfPresent(TradeCategory.self, forKey: .defaultTrade) ?? .cleaning
        self.brandAccentHex = try c.decodeIfPresent(String.self, forKey: .brandAccentHex) ?? "#EA580C"
        self.logoFilename = try c.decodeIfPresent(String.self, forKey: .logoFilename)
        self.defaultCurrencyCode = try c.decodeIfPresent(String.self, forKey: .defaultCurrencyCode) ?? (Locale.current.currency?.identifier ?? "USD")
        self.defaultTaxRatePercent = try c.decodeIfPresent(Decimal.self, forKey: .defaultTaxRatePercent) ?? 0
    }
}

public struct Job: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var reportNumber: String
    public var clientId: UUID?
    public var clientName: String
    public var clientPhone: String
    public var clientAddress: String
    public var trade: TradeCategory
    public var status: JobStatus
    public var createdAt: Date
    public var updatedAt: Date
    public var notes: String
    public var photoPairs: [PhotoPair]
    public var lineItems: [InvoiceLineItem]
    public var taxRatePercent: Decimal
    public var currencyCode: String
    public var clientSignatureFilename: String?
    public var signedByName: String?
    public var signedAt: Date?
    public var isSample: Bool

    public init(
        id: UUID = UUID(),
        reportNumber: String,
        clientId: UUID? = nil,
        clientName: String,
        clientPhone: String = "",
        clientAddress: String = "",
        trade: TradeCategory = .cleaning,
        status: JobStatus = .inProgress,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        notes: String = "",
        photoPairs: [PhotoPair] = [],
        lineItems: [InvoiceLineItem] = [],
        taxRatePercent: Decimal = 0,
        currencyCode: String = "USD",
        clientSignatureFilename: String? = nil,
        signedByName: String? = nil,
        signedAt: Date? = nil,
        isSample: Bool = false
    ) {
        self.id = id
        self.reportNumber = reportNumber
        self.clientId = clientId
        self.clientName = clientName
        self.clientPhone = clientPhone
        self.clientAddress = clientAddress
        self.trade = trade
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.notes = notes
        self.photoPairs = photoPairs
        self.lineItems = lineItems
        self.taxRatePercent = taxRatePercent
        self.currencyCode = currencyCode
        self.clientSignatureFilename = clientSignatureFilename
        self.signedByName = signedByName
        self.signedAt = signedAt
        self.isSample = isSample
    }

    public var completedPairCount: Int {
        photoPairs.filter(\.isComplete).count
    }

    /// Count of photo areas that already have a Before photo but still need a matching After shot.
    public var missingAfterCount: Int {
        photoPairs.filter { $0.before != nil && $0.after == nil }.count
    }

    public var allMediaFilenames: [String] {
        var files: [String] = []
        for pair in photoPairs {
            if let b = pair.before?.filename { files.append(b) }
            if let a = pair.after?.filename { files.append(a) }
        }
        if let sig = clientSignatureFilename {
            files.append(sig)
        }
        return files
    }
}
