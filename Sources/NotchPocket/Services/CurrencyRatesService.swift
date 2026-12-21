import Foundation
import Observation
import NotchPocketCore

@MainActor
@Observable
final class CurrencyRatesService {
    var rates: [String: Double] = UnitConverter.fallbackCurrencyRates
    var lastUpdated: Date?
    var isFetching = false

    func refreshIfStale() {
        if let lastUpdated, Date().timeIntervalSince(lastUpdated) < 43200 { return }
        guard !isFetching else { return }
        isFetching = true
        Task {
            defer { isFetching = false }
            guard let url = URL(string: "https://api.frankfurter.app/latest?from=EUR") else { return }
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                struct Resp: Decodable {
                    let rates: [String: Double]
                }
                let decoded = try JSONDecoder().decode(Resp.self, from: data)
                var merged = UnitConverter.fallbackCurrencyRates
                merged["EUR"] = 1.0
                for (code, rate) in decoded.rates {
                    merged[code] = rate
                }
                rates = merged
                lastUpdated = Date()
            } catch {
                // Keep fallback rates offline
            }
        }
    }
}
