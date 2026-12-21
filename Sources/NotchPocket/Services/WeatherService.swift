import Foundation
import Observation

struct HourlyForecastPoint: Identifiable {
    let id: String
    let hourLabel: String
    let tempC: Double
    let code: Int
}

struct DailyForecastPoint: Identifiable {
    let id: String
    let dayLabel: String
    let minC: Double
    let maxC: Double
    let code: Int
}

private struct PersistedCity: Codable {
    var name: String
    var latitude: Double
    var longitude: Double
}

@MainActor
@Observable
final class WeatherService {
    private let cityFile = "weather_city.json"
    var cityName: String = "Prague"
    var latitude: Double = 50.0755
    var longitude: Double = 14.4378

    var currentTempC: Double?
    var windKmh: Double = 0
    var humidity: Int = 0
    var weatherCode: Int = 0
    var hourly: [HourlyForecastPoint] = []
    var daily: [DailyForecastPoint] = []
    var isLoading = false
    var errorMessage: String?

    private var lastFetch: Date = .distantPast

    init() {
        if let saved = AppStorageDirectory.load(PersistedCity.self, from: cityFile) {
            cityName = saved.name
            latitude = saved.latitude
            longitude = saved.longitude
        }
    }

    func fetchIfStale() {
        if currentTempC != nil && Date().timeIntervalSince(lastFetch) < 1800 { return }
        Task { await fetchForecast() }
    }

    func searchCityAndFetch(query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encoded)&count=1&language=en") else {
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            struct GeoResponse: Decodable {
                struct Result: Decodable {
                    let name: String
                    let latitude: Double
                    let longitude: Double
                    let country: String?
                }
                let results: [Result]?
            }
            let decoded = try JSONDecoder().decode(GeoResponse.self, from: data)
            guard let first = decoded.results?.first else {
                errorMessage = "City not found."
                isLoading = false
                return
            }
            cityName = first.name
            latitude = first.latitude
            longitude = first.longitude
            AppStorageDirectory.save(PersistedCity(name: cityName, latitude: latitude, longitude: longitude), to: cityFile)
            lastFetch = .distantPast
            await fetchForecast()
        } catch {
            errorMessage = "Network error."
            isLoading = false
        }
    }

    func fetchForecast() async {
        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(latitude)&longitude=\(longitude)&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=7"
        guard let url = URL(string: urlString) else { return }
        isLoading = true
        errorMessage = nil

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            currentTempC = decoded.current.temperature_2m
            humidity = decoded.current.relative_humidity_2m
            weatherCode = decoded.current.weather_code
            windKmh = decoded.current.wind_speed_10m

            // Pick next 12 hours starting from current hour prefix
            let nowHourPrefix = String(decoded.current.time.prefix(13))
            let startIdx = decoded.hourly.time.firstIndex(where: { $0.hasPrefix(nowHourPrefix) }) ?? 0
            let sliceEnd = min(decoded.hourly.time.count, startIdx + 12)
            hourly = (startIdx..<sliceEnd).map { i in
                let rawTime = decoded.hourly.time[i]
                let label = rawTime.split(separator: "T").last.map { String($0.prefix(5)) } ?? rawTime
                return HourlyForecastPoint(
                    id: rawTime,
                    hourLabel: i == startIdx ? "Now" : label,
                    tempC: decoded.hourly.temperature_2m[i],
                    code: decoded.hourly.weather_code[i]
                )
            }

            let inFmt = DateFormatter()
            inFmt.dateFormat = "yyyy-MM-dd"
            let outFmt = DateFormatter()
            outFmt.dateFormat = "EEE"
            daily = decoded.daily.time.indices.map { i in
                let raw = decoded.daily.time[i]
                let label: String
                if i == 0 {
                    label = "Today"
                } else if let date = inFmt.date(from: raw) {
                    label = outFmt.string(from: date)
                } else {
                    label = raw
                }
                return DailyForecastPoint(
                    id: raw,
                    dayLabel: label,
                    minC: decoded.daily.temperature_2m_min[i],
                    maxC: decoded.daily.temperature_2m_max[i],
                    code: decoded.daily.weather_code[i]
                )
            }

            lastFetch = Date()
            isLoading = false
        } catch {
            errorMessage = "Could not load weather."
            isLoading = false
        }
    }

    static func symbol(for code: Int) -> String {
        switch code {
        case 0: return "sun.max.fill"
        case 1, 2: return "cloud.sun.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67: return "cloud.rain.fill"
        case 71...77: return "cloud.snow.fill"
        case 80...82: return "cloud.heavyrain.fill"
        case 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.sun.fill"
        }
    }

    static func conditionLabel(for code: Int) -> String {
        switch code {
        case 0: return "Clear sky"
        case 1: return "Mainly clear"
        case 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Foggy"
        case 51...57: return "Drizzle"
        case 61...67: return "Rain"
        case 71...77: return "Snow"
        case 80...82: return "Showers"
        case 95...99: return "Thunderstorm"
        default: return "Variable"
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    struct Current: Decodable {
        let time: String
        let temperature_2m: Double
        let relative_humidity_2m: Int
        let weather_code: Int
        let wind_speed_10m: Double
    }
    struct Hourly: Decodable {
        let time: [String]
        let temperature_2m: [Double]
        let weather_code: [Int]
    }
    struct Daily: Decodable {
        let time: [String]
        let weather_code: [Int]
        let temperature_2m_max: [Double]
        let temperature_2m_min: [Double]
    }
    let current: Current
    let hourly: Hourly
    let daily: Daily
}
