import Foundation

public enum UnitCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case length
    case weight
    case temperature
    case data
    case speed
    case time
    case area
    case volume
    case currency

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .length: return "Length"
        case .weight: return "Weight"
        case .temperature: return "Temp"
        case .data: return "Data"
        case .speed: return "Speed"
        case .time: return "Time"
        case .area: return "Area"
        case .volume: return "Volume"
        case .currency: return "Currency"
        }
    }

    public var symbolName: String {
        switch self {
        case .length: return "ruler"
        case .weight: return "scalemass"
        case .temperature: return "thermometer.medium"
        case .data: return "internaldrive"
        case .speed: return "speedometer"
        case .time: return "clock"
        case .area: return "square.dashed"
        case .volume: return "drop"
        case .currency: return "eurosign.circle"
        }
    }

    public var units: [UnitDefinition] {
        switch self {
        case .length:
            return [
                UnitDefinition(id: "mm", name: "Millimeter", factorToBase: 0.001),
                UnitDefinition(id: "cm", name: "Centimeter", factorToBase: 0.01),
                UnitDefinition(id: "m", name: "Meter", factorToBase: 1.0),
                UnitDefinition(id: "km", name: "Kilometer", factorToBase: 1000.0),
                UnitDefinition(id: "in", name: "Inch", factorToBase: 0.0254),
                UnitDefinition(id: "ft", name: "Foot", factorToBase: 0.3048),
                UnitDefinition(id: "yd", name: "Yard", factorToBase: 0.9144),
                UnitDefinition(id: "mi", name: "Mile", factorToBase: 1609.344)
            ]
        case .weight:
            return [
                UnitDefinition(id: "mg", name: "Milligram", factorToBase: 0.001),
                UnitDefinition(id: "g", name: "Gram", factorToBase: 1.0),
                UnitDefinition(id: "kg", name: "Kilogram", factorToBase: 1000.0),
                UnitDefinition(id: "t", name: "Metric Ton", factorToBase: 1_000_000.0),
                UnitDefinition(id: "oz", name: "Ounce", factorToBase: 28.349523125),
                UnitDefinition(id: "lb", name: "Pound", factorToBase: 453.59237)
            ]
        case .temperature:
            return [
                UnitDefinition(id: "C", name: "Celsius", factorToBase: 1.0),
                UnitDefinition(id: "F", name: "Fahrenheit", factorToBase: 1.0),
                UnitDefinition(id: "K", name: "Kelvin", factorToBase: 1.0)
            ]
        case .data:
            return [
                UnitDefinition(id: "B", name: "Byte", factorToBase: 1.0),
                UnitDefinition(id: "KB", name: "Kilobyte (10³)", factorToBase: 1_000.0),
                UnitDefinition(id: "MB", name: "Megabyte (10⁶)", factorToBase: 1_000_000.0),
                UnitDefinition(id: "GB", name: "Gigabyte (10⁹)", factorToBase: 1_000_000_000.0),
                UnitDefinition(id: "TB", name: "Terabyte (10¹²)", factorToBase: 1_000_000_000_000.0),
                UnitDefinition(id: "KiB", name: "Kibibyte (2¹⁰)", factorToBase: 1_024.0),
                UnitDefinition(id: "MiB", name: "Mebibyte (2²⁰)", factorToBase: 1_048_576.0),
                UnitDefinition(id: "GiB", name: "Gibibyte (2³⁰)", factorToBase: 1_073_741_824.0)
            ]
        case .speed:
            return [
                UnitDefinition(id: "m/s", name: "m/s", factorToBase: 1.0),
                UnitDefinition(id: "km/h", name: "km/h", factorToBase: 1.0 / 3.6),
                UnitDefinition(id: "mph", name: "mph", factorToBase: 0.44704),
                UnitDefinition(id: "kn", name: "Knot", factorToBase: 0.514444)
            ]
        case .time:
            return [
                UnitDefinition(id: "ms", name: "Millisecond", factorToBase: 0.001),
                UnitDefinition(id: "s", name: "Second", factorToBase: 1.0),
                UnitDefinition(id: "min", name: "Minute", factorToBase: 60.0),
                UnitDefinition(id: "h", name: "Hour", factorToBase: 3600.0),
                UnitDefinition(id: "d", name: "Day", factorToBase: 86400.0),
                UnitDefinition(id: "wk", name: "Week", factorToBase: 604800.0)
            ]
        case .area:
            return [
                UnitDefinition(id: "cm²", name: "Square cm", factorToBase: 0.0001),
                UnitDefinition(id: "m²", name: "Square m", factorToBase: 1.0),
                UnitDefinition(id: "ha", name: "Hectare", factorToBase: 10_000.0),
                UnitDefinition(id: "km²", name: "Square km", factorToBase: 1_000_000.0),
                UnitDefinition(id: "ft²", name: "Square ft", factorToBase: 0.09290304),
                UnitDefinition(id: "ac", name: "Acre", factorToBase: 4046.8564224)
            ]
        case .volume:
            return [
                UnitDefinition(id: "ml", name: "Milliliter", factorToBase: 0.001),
                UnitDefinition(id: "L", name: "Liter", factorToBase: 1.0),
                UnitDefinition(id: "m³", name: "Cubic meter", factorToBase: 1000.0),
                UnitDefinition(id: "fl oz", name: "US fl oz", factorToBase: 0.0295735296),
                UnitDefinition(id: "cup", name: "US cup", factorToBase: 0.2365882365),
                UnitDefinition(id: "gal", name: "US gallon", factorToBase: 3.785411784)
            ]
        case .currency:
            return [
                UnitDefinition(id: "EUR", name: "Euro", factorToBase: 1.0),
                UnitDefinition(id: "CZK", name: "Czech Koruna", factorToBase: 1.0),
                UnitDefinition(id: "USD", name: "US Dollar", factorToBase: 1.0),
                UnitDefinition(id: "GBP", name: "British Pound", factorToBase: 1.0),
                UnitDefinition(id: "CHF", name: "Swiss Franc", factorToBase: 1.0),
                UnitDefinition(id: "PLN", name: "Polish Zloty", factorToBase: 1.0),
                UnitDefinition(id: "JPY", name: "Japanese Yen", factorToBase: 1.0)
            ]
        }
    }
}

public struct UnitDefinition: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let factorToBase: Double

    public init(id: String, name: String, factorToBase: Double) {
        self.id = id
        self.name = name
        self.factorToBase = factorToBase
    }
}

public enum UnitConverter {
    /// Fallback EUR-based rates used offline or before first fetch.
    public static let fallbackCurrencyRates: [String: Double] = [
        "EUR": 1.0,
        "CZK": 25.10,
        "USD": 1.08,
        "GBP": 0.84,
        "CHF": 0.94,
        "PLN": 4.26,
        "JPY": 162.0
    ]

    public static func convert(
        value: Double,
        category: UnitCategory,
        from fromID: String,
        to toID: String,
        currencyRates: [String: Double] = fallbackCurrencyRates
    ) -> Double {
        if fromID == toID { return value }

        if category == .temperature {
            let celsius: Double
            switch fromID {
            case "F": celsius = (value - 32.0) * 5.0 / 9.0
            case "K": celsius = value - 273.15
            default: celsius = value
            }
            switch toID {
            case "F": return celsius * 9.0 / 5.0 + 32.0
            case "K": return celsius + 273.15
            default: return celsius
            }
        }

        if category == .currency {
            guard let fromRate = currencyRates[fromID], fromRate > 0,
                  let toRate = currencyRates[toID], toRate > 0 else {
                return value
            }
            let eurValue = value / fromRate
            return eurValue * toRate
        }

        let units = category.units
        guard let fromUnit = units.first(where: { $0.id == fromID }),
              let toUnit = units.first(where: { $0.id == toID }),
              toUnit.factorToBase > 0 else {
            return value
        }
        return (value * fromUnit.factorToBase) / toUnit.factorToBase
    }

    public static func format(_ value: Double) -> String {
        if value == 0 { return "0" }
        let absVal = abs(value)
        if absVal >= 1_000_000 || absVal < 0.0001 {
            return String(format: "%.4g", value)
        }
        if absVal.truncatingRemainder(dividingBy: 1) == 0 && absVal < 1_000_000 {
            return String(format: "%.0f", value)
        }
        let formatter = NumberFormatter()
        formatter.maximumFractionDigits = absVal >= 100 ? 2 : 4
        formatter.minimumFractionDigits = 0
        formatter.usesGroupingSeparator = true
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.4f", value)
    }
}
