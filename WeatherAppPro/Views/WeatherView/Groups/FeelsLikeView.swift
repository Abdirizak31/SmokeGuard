//
//  AdvisoryView.swift (was FeelsLikeView)
//  WeatherAppPro
//
//  Refactored for SmokeGuard — Wildfire Smoke & Air Quality App
//

import SwiftUI

struct FeelsLikeView: View {
    let advisoryTitle: String
    let advisoryBody: String
    @Binding var darkMode: Bool
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("👥")
                Text("ADVISORY")
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.6))
            
            Text(advisoryTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.orange)
                .padding(.top, 6)
            
            Spacer()
            
            HStack {
                Text(advisoryBody)
                    .multilineTextAlignment(.leading)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                
                Spacer()
            }
        }
        .frame(minWidth: 0, maxWidth: .infinity)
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
    FeelsLikeView(
        advisoryTitle: "Health Alert",
        advisoryBody: "Athletes: Move your outdoor training indoors. Heavy plume incoming.",
        darkMode: .constant(true)
    )
    .padding()
    .background(Color.black)
}
