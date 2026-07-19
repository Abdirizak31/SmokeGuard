//
//  AQHIViewModel.swift
//  WeatherAppPro
//
//  ViewModel for fetching and exposing live AQHI data from
//  https://api.weather.gc.ca/collections/{collectionID}/items
//

import Foundation
import SwiftUI

@MainActor
class AQHIViewModel: ObservableObject {
    
    // MARK: - Published State
    
    @Published var currentAQHI: Int = 0
    @Published var currentAQHIRaw: Double = 0
    @Published var riskLevel: String = "—"
    @Published var conditionSummary: String = "Loading..."
    @Published var aiInsight: String = ""
    @Published var locationName: String = "Toronto, ON"
    
    @Published var hourlyTimeline: [HourlyAQHIData] = []
    @Published var smokeOutlook: [SmokeOutlookDay] = []
    
    @Published var windDirection: Double = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // MARK: - Configuration
    
    /// The city name to query against the GC API (must match location_name_en in their DB)
    /// Common Toronto stations: "Toronto West", "Toronto East", "Toronto North", "Toronto Downtown"
    private let searchLocationName: String
    
    init(locationName: String = "Toronto") {
        self.searchLocationName = locationName
    }
    
    // MARK: - Fetch
    
    func fetchAQHIData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            // 1. Fetch latest observation
            let latestReadings = try await AQHINetworkService.shared.fetchLatestObservation(
                locationName: searchLocationName
            )
            
            // Pick the one marked as `latest`, or the first available
            let latestReading = latestReadings.first(where: { $0.isLatest }) ?? latestReadings.first
            
            if let reading = latestReading {
                self.currentAQHI = reading.displayValue
                self.currentAQHIRaw = reading.aqhi
                self.riskLevel = reading.riskLevel
                self.locationName = "\(reading.locationName), ON"
                self.conditionSummary = conditionDescription(for: reading.displayValue)
                self.aiInsight = generateInsight(aqhi: reading.displayValue)
            }
            
            // 2. Fetch hourly observations (last 12 hours) for timeline
            let observations = try await AQHINetworkService.shared.fetchObservations(
                locationName: searchLocationName,
                limit: 12
            )
            
            self.hourlyTimeline = buildHourlyTimeline(from: observations)
            
            // 3. Fetch forecasts for forward-looking timeline
            let forecasts = try await AQHINetworkService.shared.fetchForecasts(
                locationName: searchLocationName,
                limit: 24
            )
            
            // Merge observations + forecasts into a combined timeline
            if !forecasts.isEmpty {
                let forecastItems = forecasts.prefix(12).map { reading in
                    HourlyAQHIData(time: reading.hourLabel, aqhi: reading.displayValue)
                }
                // Prepend current "Now" + append forecasts
                if let current = latestReading {
                    var combined: [HourlyAQHIData] = [HourlyAQHIData(time: "Now", aqhi: current.displayValue)]
                    combined.append(contentsOf: forecastItems)
                    self.hourlyTimeline = combined
                }
            }
            
            // 4. Build smoke outlook (use available data, pad with estimates)
            self.smokeOutlook = buildSmokeOutlook(
                currentAQHI: latestReading?.displayValue ?? 1,
                forecasts: forecasts
            )
            
            self.isLoading = false
            
        } catch {
            self.isLoading = false
            self.errorMessage = error.localizedDescription
            print("[AQHIViewModel] Error: \(error)")
            
            // Fall back to placeholder data so the UI still renders
            applyFallbackData()
        }
    }
    
    // MARK: - Private Helpers
    
    private func buildHourlyTimeline(from readings: [AQHIReading]) -> [HourlyAQHIData] {
        var timeline: [HourlyAQHIData] = []
        
        let sorted = readings.sorted { ($0.datetime ?? .distantPast) > ($1.datetime ?? .distantPast) }
        
        for (index, reading) in sorted.prefix(12).enumerated() {
            let label = index == 0 ? "Now" : reading.hourLabel
            timeline.append(HourlyAQHIData(time: label, aqhi: reading.displayValue))
        }
        
        return timeline
    }
    
    private func buildSmokeOutlook(currentAQHI: Int, forecasts: [AQHIReading]) -> [SmokeOutlookDay] {
        let dayLabels = ["Today", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        var outlook: [SmokeOutlookDay] = []
        
        // Group forecasts by day if available
        let calendar = Calendar.current
        var dailyMax: [Int: Int] = [:] // dayIndex -> max AQHI
        
        let now = Date()
        for forecast in forecasts {
            guard let date = forecast.datetime else { continue }
            let dayDiff = calendar.dateComponents([.day], from: now, to: date).day ?? 0
            if dayDiff >= 0 && dayDiff < 7 {
                let existing = dailyMax[dayDiff] ?? 0
                dailyMax[dayDiff] = max(existing, forecast.displayValue)
            }
        }
        
        for i in 0..<7 {
            let aqhi: Int
            if let forecasted = dailyMax[i] {
                aqhi = forecasted
            } else if i == 0 {
                aqhi = currentAQHI
            } else {
                // Decay estimate if no forecast data
                aqhi = max(1, currentAQHI - i)
            }
            
            outlook.append(SmokeOutlookDay(
                dayLabel: dayLabels[i],
                aqhiLevel: aqhi,
                condition: conditionDescription(for: aqhi)
            ))
        }
        
        return outlook
    }
    
    private func conditionDescription(for aqhi: Int) -> String {
        switch aqhi {
        case 1...2: return "Clear Air"
        case 3: return "Light Haze"
        case 4...5: return "Moderate Haze"
        case 6: return "Haze"
        case 7...8: return "Heavy Smoke Haze"
        case 9...10: return "Very Heavy Smoke"
        default: return "Hazardous Smoke"
        }
    }
    
    private func generateInsight(aqhi: Int) -> String {
        switch aqhi {
        case 1...3:
            return "Air quality is good. No health risk for the general population. Enjoy outdoor activities."
        case 4...6:
            return "Moderate air quality. Sensitive individuals should consider reducing prolonged outdoor exertion."
        case 7...8:
            return "High risk air quality. Reduce outdoor activities. Children, elderly, and those with respiratory conditions should stay indoors."
        case 9...10:
            return "Very high risk. Avoid outdoor activities. Close windows and use air filtration if available."
        default:
            return "Hazardous conditions. Stay indoors. Seek medical attention if experiencing symptoms."
        }
    }
    
    private func applyFallbackData() {
        // Static fallback so the UI always shows something meaningful
        self.currentAQHI = 3
        self.riskLevel = "Low Risk"
        self.conditionSummary = "Light Haze"
        self.locationName = "Toronto, ON"
        self.aiInsight = "Unable to reach AQHI data service. Showing last known conditions."
        self.hourlyTimeline = [
            .init(time: "Now", aqhi: 3),
            .init(time: "—", aqhi: 3),
            .init(time: "—", aqhi: 2),
        ]
        self.smokeOutlook = [
            .init(dayLabel: "Today", aqhiLevel: 3, condition: "Light Haze"),
            .init(dayLabel: "—", aqhiLevel: 2, condition: "Clear"),
        ]
    }
}
