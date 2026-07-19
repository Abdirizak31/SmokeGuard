//
//  HourlyViewItem.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Wildfire Smoke & Air Quality App
//

import SwiftUI

struct HourlyAQHIData: Hashable {
    let time: String
    let aqhi: Int
    
    /// SF Symbol name representing smoke/haze intensity
    var iconName: String {
        switch aqhi {
        case 1...3: return "aqi.low"
        case 4...6: return "aqi.medium"
        case 7...10: return "smoke.fill"
        default: return "exclamationmark.triangle.fill"
        }
    }
    
    /// Color representing AQHI severity
    var levelColor: Color {
        switch aqhi {
        case 1...3: return .green
        case 4...6: return .yellow
        case 7...10: return .orange
        default: return .red
        }
    }
}

struct HourlyViewItem: View {
    let data: HourlyAQHIData
    
    var body: some View {
        VStack(spacing: 6) {
            Text(data.time)
                .font(.system(size: 14, weight: .medium))
            
            Image(systemName: data.iconName)
                .font(.system(size: 26))
                .foregroundStyle(data.levelColor)
                .padding(.vertical, 2)
            
            Text("\(data.aqhi)")
                .font(.system(size: 20, weight: .semibold))
        }
        .shadow(color: .black.opacity(0.2), radius: 3, x: 0, y: 0)
        .foregroundStyle(Color.white)
    }
}

#Preview {
    HStack(spacing: 26) {
        HourlyViewItem(data: HourlyAQHIData(time: "Now", aqhi: 7))
        HourlyViewItem(data: HourlyAQHIData(time: "8 PM", aqhi: 8))
        HourlyViewItem(data: HourlyAQHIData(time: "9 PM", aqhi: 8))
        HourlyViewItem(data: HourlyAQHIData(time: "10 PM", aqhi: 7))
        HourlyViewItem(data: HourlyAQHIData(time: "11 PM", aqhi: 6))
    }
    .padding()
    .background(Color.black)
}
