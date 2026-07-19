//
//  HourlyView.swift
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Wildfire Smoke & Air Quality App
//

import SwiftUI

struct HourlyView: View {
    let data: [HourlyAQHIData]
    @Binding var darkMode: Bool
    
    var body: some View {
        VStack {
            Spacer()
            
            VStack(alignment: .leading) {
                Text("Smoke intensity peaks between 7–9 PM as plume drifts south. Conditions ease after midnight.")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.leading)
                
                Divider()
                    .padding(.vertical, 5)
                
                if !data.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 26) {
                            ForEach(data, id: \.self) { item in
                                HourlyViewItem(data: item)
                            }
                        }
                    }
                } else {
                    SkeletonView()
                        .frame(height: 100)
                }
            }
            .padding()
            .background(
                ZStack {
                    BlurView(darkMode: $darkMode)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
            )
            
            Spacer()
        }
    }
}

#Preview {
    let sampleData: [HourlyAQHIData] = [
        .init(time: "Now", aqhi: 7),
        .init(time: "8 PM", aqhi: 8),
        .init(time: "9 PM", aqhi: 8),
        .init(time: "10 PM", aqhi: 7),
        .init(time: "11 PM", aqhi: 6),
        .init(time: "12 AM", aqhi: 5),
        .init(time: "1 AM", aqhi: 4),
        .init(time: "2 AM", aqhi: 3),
    ]
    HourlyView(data: sampleData, darkMode: .constant(true))
}
