import SwiftUI

struct WeatherToolView: View {
    @Bindable var appState: AppState
    @State private var cityQuery = ""

    var body: some View {
        let w = appState.weather
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Text(w.cityName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 5) {
                    TextField("Search city…", text: $cityQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.white)
                        .frame(width: 120)
                        .onTapGesture { appState.onRequestFocus?() }
                        .onSubmit { searchCity() }
                    Button(action: searchCity) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 10.5))
                            .foregroundStyle(NotchTheme.secondaryText)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 7).fill(NotchTheme.cardBackground))
            }

            if let temp = w.currentTempC {
                NotchCard(padding: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: WeatherService.symbol(for: w.weatherCode))
                            .font(.system(size: 28))
                            .foregroundStyle(Color(hex: "#5AC8FA"))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(String(format: "%.0f°C", temp))
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                            Text(WeatherService.conditionLabel(for: w.weatherCode))
                                .font(.system(size: 11))
                                .foregroundStyle(NotchTheme.secondaryText)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("Wind \(Int(w.windKmh)) km/h")
                            Text("Humidity \(w.humidity)%")
                        }
                        .font(.system(size: 10.5))
                        .foregroundStyle(NotchTheme.secondaryText)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(w.hourly) { point in
                            VStack(spacing: 4) {
                                Text(point.hourLabel)
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NotchTheme.tertiaryText)
                                Image(systemName: WeatherService.symbol(for: point.code))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color(hex: "#5AC8FA"))
                                Text(String(format: "%.0f°", point.tempC))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 44)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                        }
                    }
                }

                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(w.daily) { day in
                            HStack {
                                Text(day.dayLabel)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.white)
                                    .frame(width: 48, alignment: .leading)
                                Image(systemName: WeatherService.symbol(for: day.code))
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color(hex: "#5AC8FA"))
                                Spacer()
                                Text(String(format: "%.0f° / %.0f°", day.minC, day.maxC))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(NotchTheme.secondaryText)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.cardBackground))
                        }
                    }
                }
            } else if w.isLoading {
                ProgressView("Loading weather…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                NotchCard {
                    Text(w.errorMessage ?? "Weather unavailable offline.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(NotchTheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .onAppear {
            appState.weather.fetchIfStale()
        }
    }

    private func searchCity() {
        let q = cityQuery
        cityQuery = ""
        Task { await appState.weather.searchCityAndFetch(query: q) }
    }
}
