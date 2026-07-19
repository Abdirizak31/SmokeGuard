//
//  AQHIService.swift
//  WeatherAppPro
//
//  Environment Canada GeoMet OGC API — AQHI Observations & Forecasts
//  Base: https://api.weather.gc.ca/collections/{collectionID}/items
//
//  Collections used:
//    • aqhi-observations-realtime  — current hourly AQHI readings
//    • aqhi-forecasts-realtime     — hourly AQHI forecasts (next 24-48h)
//

import Foundation

// MARK: - API Endpoints

enum AQHICollection: String {
    case observations = "aqhi-observations-realtime"
    case forecasts = "aqhi-forecasts-realtime"
}

struct AQHIEndpoints {
    private static let baseURL = "https://api.weather.gc.ca/collections"
    
    /// Build the items URL for a given collection
    /// Pattern: https://api.weather.gc.ca/collections/{collectionID}/items
    static func itemsURL(collection: AQHICollection, queryParams: [String: String] = [:]) -> URL? {
        var components = URLComponents(string: "\(baseURL)/\(collection.rawValue)/items")
        
        var items = queryParams.map { URLQueryItem(name: $0.key, value: $0.value) }
        items.append(URLQueryItem(name: "f", value: "json"))
        components?.queryItems = items
        
        return components?.url
    }
    
    /// Fetch latest AQHI observation for a location name (e.g. "Toronto")
    static func observationsURL(locationName: String, limit: Int = 24) -> URL? {
        return itemsURL(collection: .observations, queryParams: [
            "location_name_en": locationName,
            "limit": "\(limit)",
            "sortby": "-observation_datetime"
        ])
    }
    
    /// Fetch latest observation marked as `latest=true`
    static func latestObservationURL(locationName: String) -> URL? {
        return itemsURL(collection: .observations, queryParams: [
            "location_name_en": locationName,
            "latest": "true",
            "limit": "5"
        ])
    }
    
    /// Fetch AQHI forecasts for a location
    static func forecastsURL(locationName: String, limit: Int = 24) -> URL? {
        return itemsURL(collection: .forecasts, queryParams: [
            "location_name_en": locationName,
            "limit": "\(limit)",
            "sortby": "-forecast_datetime"
        ])
    }
}

// MARK: - Response DTOs (GeoJSON Feature Collection)

struct AQHIFeatureCollection: Codable {
    let type: String
    let features: [AQHIFeature]
    let numberMatched: Int
    let numberReturned: Int
}

struct AQHIFeature: Codable {
    let type: String
    let id: String
    let geometry: AQHIGeometry
    let properties: AQHIProperties
}

struct AQHIGeometry: Codable {
    let type: String
    let coordinates: [Double] // [lon, lat]
}

struct AQHIProperties: Codable {
    let id: String
    let aqhiType: String
    let locationNameEn: String
    let locationNameFr: String
    let locationId: String
    let aqhi: Double
    
    // Observation-specific
    let observationDatetime: String?
    let observationDatetimeTextEn: String?
    let observationType: String?
    let latest: Bool?
    
    // Forecast-specific
    let forecastDatetime: String?
    let forecastDatetimeTextEn: String?
    let forecastType: String?
    let publicationDatetime: String?
    
    let specialNotesEn: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case aqhiType = "aqhi_type"
        case locationNameEn = "location_name_en"
        case locationNameFr = "location_name_fr"
        case locationId = "location_id"
        case aqhi
        case observationDatetime = "observation_datetime"
        case observationDatetimeTextEn = "observation_datetime_text_en"
        case observationType = "observation_type"
        case latest
        case forecastDatetime = "forecast_datetime"
        case forecastDatetimeTextEn = "forecast_datetime_text_en"
        case forecastType = "forecast_type"
        case publicationDatetime = "publication_datetime"
        case specialNotesEn = "special_notes_en"
    }
}

// MARK: - Domain Models

struct AQHIReading {
    let locationName: String
    let locationId: String
    let aqhi: Double
    let datetime: Date?
    let datetimeText: String
    let isLatest: Bool
    let specialNotes: String?
    
    /// Rounded AQHI for display (1-10+)
    var displayValue: Int {
        let rounded = Int(aqhi.rounded())
        return max(1, rounded)
    }
    
    /// Risk category
    var riskLevel: String {
        switch displayValue {
        case 1...3: return "Low Risk"
        case 4...6: return "Moderate Risk"
        case 7...10: return "High Risk"
        default: return "Very High Risk"
        }
    }
    
    /// Hour label for timeline display (e.g. "8 PM")
    var hourLabel: String {
        guard let date = datetime else { return datetimeText }
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        formatter.timeZone = TimeZone(identifier: "America/Toronto")
        return formatter.string(from: date)
    }
}

// MARK: - Network Service

actor AQHINetworkService {
    static let shared = AQHINetworkService()
    
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        return d
    }()
    
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config)
    }()
    
    /// Fetch latest AQHI observations for a city
    func fetchLatestObservation(locationName: String) async throws -> [AQHIReading] {
        guard let url = AQHIEndpoints.latestObservationURL(locationName: locationName) else {
            throw AQHIError.invalidURL
        }
        
        let collection = try await fetchFeatureCollection(from: url)
        return collection.features.map { mapToReading($0, isObservation: true) }
    }
    
    /// Fetch recent AQHI observations (hourly history)
    func fetchObservations(locationName: String, limit: Int = 24) async throws -> [AQHIReading] {
        guard let url = AQHIEndpoints.observationsURL(locationName: locationName, limit: limit) else {
            throw AQHIError.invalidURL
        }
        
        let collection = try await fetchFeatureCollection(from: url)
        return collection.features.map { mapToReading($0, isObservation: true) }
    }
    
    /// Fetch AQHI forecasts (next 24h)
    func fetchForecasts(locationName: String, limit: Int = 24) async throws -> [AQHIReading] {
        guard let url = AQHIEndpoints.forecastsURL(locationName: locationName, limit: limit) else {
            throw AQHIError.invalidURL
        }
        
        let collection = try await fetchFeatureCollection(from: url)
        return collection.features.map { mapToReading($0, isObservation: false) }
    }
    
    // MARK: - Private
    
    private func fetchFeatureCollection(from url: URL) async throws -> AQHIFeatureCollection {
        let (data, response) = try await session.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AQHIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw AQHIError.serverError(statusCode: httpResponse.statusCode)
        }
        
        return try decoder.decode(AQHIFeatureCollection.self, from: data)
    }
    
    private func mapToReading(_ feature: AQHIFeature, isObservation: Bool) -> AQHIReading {
        let props = feature.properties
        let isoString = isObservation ? props.observationDatetime : props.forecastDatetime
        let textString = isObservation
            ? (props.observationDatetimeTextEn ?? "")
            : (props.forecastDatetimeTextEn ?? "")
        
        var date: Date?
        if let isoString = isoString {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            date = formatter.date(from: isoString)
            if date == nil {
                // Try without fractional seconds
                formatter.formatOptions = [.withInternetDateTime]
                date = formatter.date(from: isoString)
            }
        }
        
        return AQHIReading(
            locationName: props.locationNameEn,
            locationId: props.locationId,
            aqhi: props.aqhi,
            datetime: date,
            datetimeText: textString,
            isLatest: props.latest ?? false,
            specialNotes: props.specialNotesEn
        )
    }
}

// MARK: - Errors

enum AQHIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int)
    case noData
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid AQHI API URL"
        case .invalidResponse: return "Invalid response from AQHI API"
        case .serverError(let code): return "AQHI API error (HTTP \(code))"
        case .noData: return "No AQHI data available for this location"
        }
    }
}
