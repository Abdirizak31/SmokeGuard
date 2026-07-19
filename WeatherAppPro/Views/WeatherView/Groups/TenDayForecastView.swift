//
//  TenDayForecastView.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Regional Smoke Outlook
//

import SwiftUI

struct SmokeOutlookDay: Identifiable, Hashable {
    let id = UUID()
    let dayLabel: String
    let aqhiLevel: Int // 1-10+
    let condition: String // e.g. "Smoke", "Haze", "Clear"
}

struct TenDayForecastView: View {
    let smokeOutlookData: [SmokeOutlookDay]
    let currentAQHI: Int
    @Binding var darkMode: Bool
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: "calendar")
                Text("7-DAY SMOKE OUTLOOK")
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.6))
            
            if !smokeOutlookData.isEmpty {
                ForEach(smokeOutlookData) { day in
                    let isToday = day == smokeOutlookData.first
                    Divider()
                        .padding(.bottom, 4)
                    SmokeOutlookRowItem(day: day, currentAQHI: currentAQHI, isToday: isToday)
                }
            } else {
                ForEach(0..<7, id: \.self) { _ in
                    SkeletonView()
                        .frame(height: 50)
                }
            }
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

// MARK: - Row Item
struct SmokeOutlookRowItem: View {
    let day: SmokeOutlookDay
    let currentAQHI: Int
    let isToday: Bool
    
    private var barColor: LinearGradient {
        let startColor: Color = day.aqhiLevel <= 3 ? .green : (day.aqhiLevel <= 6 ? .yellow : .orange)
        let endColor: Color = day.aqhiLevel <= 6 ? .orange : .red
        return LinearGradient(colors: [startColor, endColor], startPoint: .leading, endPoint: .trailing)
    }
    
    var body: some View {
        HStack(alignment: .center) {
            Text(day.dayLabel)
                .frame(width: 55, alignment: .leading)
            
            Image(systemName: day.aqhiLevel >= 7 ? "smoke.fill" : "aqi.medium")
                .foregroundStyle(day.aqhiLevel >= 7 ? .orange : .yellow)
                .frame(width: 30)
            
            // AQHI spectrum bar (1-10+ scale)
            AQHISpectrumBar(level: day.aqhiLevel, currentLevel: isToday ? currentAQHI : nil)
                .padding(.horizontal, 5)
            
            Text("\(day.aqhiLevel)")
                .frame(width: 30, alignment: .trailing)
                .foregroundStyle(day.aqhiLevel >= 7 ? .orange : .white)
        }
        .font(.system(size: 18, weight: .medium))
        .foregroundStyle(.white)
    }
}

// MARK: - AQHI Spectrum Bar
struct AQHISpectrumBar: View {
    let level: Int       // 1-10+
    let currentLevel: Int? // Shows dot indicator if today
    
    private let maxLevel: Double = 10.0
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let filledWidth = min(CGFloat(Double(level) / maxLevel) * width, width)
            let currentPosition: CGFloat? = {
                guard let current = currentLevel else { return nil }
                return min(CGFloat(Double(current) / maxLevel) * width, width)
            }()
            
            ZStack(alignment: .leading) {
                // Background track
                RoundedRectangle(cornerRadius: 4)
                    .fill(.ultraThinMaterial)
                    .frame(height: 8)
                
                // Filled gradient bar (orange → red spectrum)
                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [.yellow, .orange, .red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: filledWidth, height: 8)
                
                // Current AQHI dot indicator
                if let pos = currentPosition {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 9, height: 9)
                        .overlay(
                            Circle()
                                .stroke(.ultraThinMaterial, lineWidth: 3)
                        )
                        .offset(x: pos - 4.5)
                }
            }
            .frame(height: 20)
        }
        .frame(height: 20)
    }
}

#Preview {
    let sampleData: [SmokeOutlookDay] = [
        .init(dayLabel: "Today", aqhiLevel: 7, condition: "Smoke"),
        .init(dayLabel: "Mon", aqhiLevel: 8, condition: "Smoke"),
        .init(dayLabel: "Tue", aqhiLevel: 6, condition: "Haze"),
        .init(dayLabel: "Wed", aqhiLevel: 5, condition: "Haze"),
        .init(dayLabel: "Thu", aqhiLevel: 4, condition: "Moderate"),
        .init(dayLabel: "Fri", aqhiLevel: 3, condition: "Light Haze"),
        .init(dayLabel: "Sat", aqhiLevel: 2, condition: "Clear"),
    ]
    TenDayForecastView(smokeOutlookData: sampleData, currentAQHI: 7, darkMode: .constant(true))
        .padding()
        .background(Color.black)
}
