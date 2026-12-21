import AppKit
import SwiftUI
import NotchPocketCore

struct UnitsToolView: View {
    @Bindable var appState: AppState
    @State private var category: UnitCategory = .length
    @State private var inputValue = "10"
    @State private var fromUnit = "km"
    @State private var toUnit = "mi"

    private var numericInput: Double {
        let normalized = inputValue.replacingOccurrences(of: ",", with: ".")
        return Double(normalized) ?? 0
    }

    private var result: Double {
        UnitConverter.convert(
            value: numericInput,
            category: category,
            from: fromUnit,
            to: toUnit,
            currencyRates: appState.currency.rates
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Unit Converter")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                if category == .currency {
                    Text(appState.currency.lastUpdated == nil ? "Offline rates" : "ECB live")
                        .font(.system(size: 10))
                        .foregroundStyle(NotchTheme.tertiaryText)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(UnitCategory.allCases) { cat in
                        let selected = (cat == category)
                        Button {
                            category = cat
                            let units = cat.units
                            fromUnit = units.first?.id ?? ""
                            toUnit = units.dropFirst().first?.id ?? fromUnit
                            if cat == .currency { appState.currency.refreshIfStale() }
                        } label: {
                            Label(cat.title, systemImage: cat.symbolName)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(selected ? .white : NotchTheme.secondaryText)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(selected ? Color.white.opacity(0.16) : NotchTheme.cardBackground))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            NotchCard(padding: 14) {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        TextField("Value", text: $inputValue)
                            .textFieldStyle(.plain)
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .onTapGesture { appState.onRequestFocus?() }
                        Picker("", selection: $fromUnit) {
                            ForEach(category.units) { u in
                                Text("\(u.id) — \(u.name)").tag(u.id)
                            }
                        }
                        .frame(width: 155)
                    }

                    HStack {
                        Divider().overlay(NotchTheme.borderStrong)
                        Button {
                            let tmp = fromUnit
                            fromUnit = toUnit
                            toUnit = tmp
                        } label: {
                            Image(systemName: "arrow.up.arrow.down")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(NotchTheme.controlBackground))
                        }
                        .buttonStyle(.plain)
                        Divider().overlay(NotchTheme.borderStrong)
                    }

                    HStack(spacing: 10) {
                        Text(UnitConverter.format(result))
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(hex: "#30D158"))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Spacer()
                        Picker("", selection: $toUnit) {
                            ForEach(category.units) { u in
                                Text("\(u.id) — \(u.name)").tag(u.id)
                            }
                        }
                        .frame(width: 155)
                    }
                }
            }

            HStack {
                Spacer()
                Button {
                    let text = "\(UnitConverter.format(result)) \(toUnit)"
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    appState.showToast("Copied \(text)")
                } label: {
                    Label("Copy Result", systemImage: "doc.on.doc")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(NotchTheme.controlBackground))
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
    }
}
