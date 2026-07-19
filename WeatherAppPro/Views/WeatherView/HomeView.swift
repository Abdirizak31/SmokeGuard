//
//  HomeView.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Wildfire Smoke & Air Quality App
//  Live data from: https://api.weather.gc.ca/collections/{collectionID}/items
//

import SwiftUI

struct WeatherView: View {
    @StateObject var weatherVM: WeatherViewModel = WeatherViewModel()
    @StateObject var aqhiVM: AQHIViewModel = AQHIViewModel(locationName: "Toronto")
    @State var city: CityModel
    @Binding var units: WeatherUnit
    @Binding var darkMode: Bool
    
    var body: some View {
        ZStack {
            // MARK: - Dark gradient base
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.04, blue: 0.04),
                    Color(red: 0.15, green: 0.08, blue: 0.03),
                    Color(red: 0.1, green: 0.06, blue: 0.02)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // MARK: - Atmospheric Turbulence Shader Layer
            // Full-screen canvas with 4-octave Perlin turbulence, freq 0.012
            // Low-opacity (~12%) organic morphing smoke, pass-through touch
            SmokeShaderBackground()
            
            // MARK: - Scrollable Content (frosted cards interactive over background)
            ScrollView(showsIndicators: false) {
                
                // MARK: 1. Top Header — Live AQHI Rating
                LocationsCurrentWeatherTopView(
                    name: aqhiVM.locationName,
                    aqhiRating: aqhiVM.currentAQHI,
                    riskLevel: aqhiVM.riskLevel,
                    conditionSummary: aqhiVM.conditionSummary,
                    aiInsight: aqhiVM.aiInsight
                )
                .padding(.top, 100)
                .padding(.bottom, 50)
                
                // MARK: 2. 24-Hour AQHI Timeline (live from GC API)
                HourlyView(data: aqhiVM.hourlyTimeline, darkMode: $darkMode)
                
                // MARK: 3. 7-Day Smoke Outlook (orange/red spectrum bar)
                TenDayForecastView(
                    smokeOutlookData: aqhiVM.smokeOutlook,
                    currentAQHI: aqhiVM.currentAQHI,
                    darkMode: $darkMode
                )
                
                // MARK: 4. Grid Cards — Advisory + Stats
                Grid {
                    GridRow {
                        AverageView(
                            maxTempToday: weatherVM.dailyWeather.first?.maxTemperature ?? 0,
                            dailyWeather: weatherVM.dailyWeather,
                            darkMode: $darkMode
                        )
                        .frame(minWidth: 0, maxWidth: .infinity)
                        
                        // 👥 ADVISORY card (was Feels Like)
                        FeelsLikeView(
                            advisoryTitle: "Health Alert",
                            advisoryBody: "Athletes: Move your outdoor training indoors. Heavy plume incoming.",
                            darkMode: $darkMode
                        )
                        .frame(minWidth: 0, maxWidth: .infinity)
                    }
                }
                
                // MARK: 5. Smoke Drift / Wind Card (native compass preserved)
                WindView(
                    windSpeed: weatherVM.currentWeather?.windSpeed ?? 0,
                    windDirection: Double(weatherVM.currentWeather?.windDeg ?? 48),
                    gustSpeed: weatherVM.currentWeather?.windGust ?? 0,
                    darkMode: $darkMode
                )
                
                // MARK: 6. Remaining utility cards
                Grid {
                    GridRow {
                        UvIndexView(uvIndex: weatherVM.currentWeather?.uvi ?? 0, darkMode: $darkMode)
                            .frame(minWidth: 0, maxWidth: .infinity)
                        
                        let sunriseTimestamp = TimeInterval(weatherVM.currentWeather?.sunrise ?? 0)
                        let sunsetTimestamp = TimeInterval(weatherVM.currentWeather?.sunset ?? 0)
                        let sunriseTime = formatTimeFromTimestamp(sunriseTimestamp, timezoneOffset: city.timeZoneOffset)
                        let sunsetTime = formatTimeFromTimestamp(sunsetTimestamp, timezoneOffset: city.timeZoneOffset)
                        
                        SunsetView(sunsetTime: sunsetTime, sunriseTime: sunriseTime, darkMode: $darkMode)
                            .frame(minWidth: 0, maxWidth: .infinity)
                    }
                }
                
                Grid {
                    GridRow {
                        VisibilityView(visibility: weatherVM.currentWeather?.visibility ?? 0, darkMode: $darkMode)
                            .frame(minWidth: 0, maxWidth: .infinity)
                        
                        HumidityView(humidity: weatherVM.currentWeather?.humidity ?? 0, drewPoint: weatherVM.currentWeather?.dewPoint ?? 0, darkMode: $darkMode)
                            .frame(minWidth: 0, maxWidth: .infinity)
                    }
                }
                
                AirQulityView(airQualityData: weatherVM.airQuality ?? AirQualityModel(from: dummyAirQulityResponseDTO), darkMode: $darkMode)
                
                Divider()
                    .overlay(Color.white.opacity(0.3))
                    .padding(.top, 10)
                    .padding(.bottom, 6)
                
                VStack {
                    Text("SmokeGuard for \(aqhiVM.locationName)")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.bottom, 3)
                    HStack(spacing: 2) {
                        Text("Data from")
                        Link(destination: URL(string: "https://api.weather.gc.ca/collections/aqhi-observations-realtime")!) {
                            Text("ECCC AQHI")
                                .underline()
                        }
                        Text("&")
                        Link(destination: URL(string: "https://firesmoke.ca")!) {
                            Text("FireSmoke.ca")
                                .underline()
                        }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.bottom, 90)
            }
            .padding()
            
            if weatherVM.errorMessage != nil {
                NetworkErrorView()
            }
        }
        .ignoresSafeArea()
        .onAppear {
            Task {
                // Fetch wind/supplementary weather data from OpenWeatherMap
                await weatherVM.fetchWeather(id: city.id, lat: city.lat, lon: city.lon, units: units)
                // Fetch live AQHI from Environment Canada GC API
                await aqhiVM.fetchAQHIData()
            }
        }
    }
}

#Preview {
    WeatherView(city: colomboCity, units: .constant(.metric), darkMode: .constant(true))
}
