//
//  WindView.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Smoke Drift / Wind Origin
//

import SwiftUI

struct WindView: View {
    let windSpeed: Double
    let windDirection: Double
    let gustSpeed: Double
    @Binding var darkMode: Bool
    
    /// Human-readable compass direction from degrees
    private func getCardinalDirection(_ degrees: Double) -> String {
        let directions = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
                          "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        let index = Int((degrees + 11.25) / 22.5) % 16
        return directions[index]
    }
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: "smoke")
                Text("SMOKE DRIFT")
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.6))
            
            HStack {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Wind")
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(windSpeed, specifier: "%.0f") km/h")
                            .foregroundColor(Color.white.opacity(0.6))
                    }
                    
                    Divider()
                    
                    HStack {
                        Text("Gusts")
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(gustSpeed, specifier: "%.0f") km/h")
                            .foregroundColor(Color.white.opacity(0.6))
                    }
                    
                    Divider()
                    
                    HStack {
                        Text("Direction")
                            .foregroundStyle(.white)
                        Spacer()
                        Text("\(windDirection, specifier: "%.0f")° \(getCardinalDirection(windDirection))")
                            .foregroundColor(.orange)
                    }
                    
                    Divider()
                    
                    HStack {
                        Text("Smoke Origin")
                            .foregroundStyle(.white)
                        Spacer()
                        Text("Northern ON")
                            .foregroundColor(.orange)
                    }
                }
                .font(.system(size: 16, weight: .medium))
                .padding(.trailing, 10)
                
                Spacer()
                
                CompassView(windDegrees: windDirection, frameSize: 140, windSpeed: windSpeed)
            }
            .padding(.top, 3)
        }
        .padding()
        .background(
            ZStack {
                BlurView(darkMode: $darkMode)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
        )
    }
}

#Preview {
    WindView(windSpeed: 18.0, windDirection: 48, gustSpeed: 28.0, darkMode: .constant(true))
        .padding()
        .background(Color.black)
}
