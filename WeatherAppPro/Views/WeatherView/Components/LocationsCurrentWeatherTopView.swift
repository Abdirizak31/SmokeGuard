//
//  LocationsCurrentWeatherTopView.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Wildfire Smoke & Air Quality App
//

import SwiftUI

struct LocationsCurrentWeatherTopView: View {
    let name: String
    let aqhiRating: Int
    let riskLevel: String
    let conditionSummary: String
    let aiInsight: String
    
    /// Risk-level color mapping
    private var riskColor: Color {
        switch aqhiRating {
        case 1...3: return .green
        case 4...6: return .yellow
        case 7...10: return .orange
        default: return .red
        }
    }
    
    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(name)
                .font(.system(size: 34, weight: .medium))
            
            Text("\(aqhiRating)")
                .font(.system(size: 96, weight: .bold))
                .padding(.vertical, -8)
            
            Text("AQHI")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
                .padding(.bottom, 2)
            
            Text("\(riskLevel) • \(conditionSummary)")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(riskColor)
                .padding(.bottom, 8)
            
            Text(aiInsight)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 0)
    }
}

#Preview {
    ZStack {
        Color.black
        LocationsCurrentWeatherTopView(
            name: "Toronto, ON",
            aqhiRating: 7,
            riskLevel: "High Risk",
            conditionSummary: "Heavy Smoke Haze",
            aiInsight: "Heavy smoke plume from northern Ontario expected through 8 pm. Air quality improves overnight as winds shift northeast."
        )
    }
}
