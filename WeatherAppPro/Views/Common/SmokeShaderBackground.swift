//
//  SmokeShaderBackground.swift
//  WeatherAppPro
//
//  Atmospheric turbulence smoke background using native SwiftUI Canvas + TimelineView
//  Replaces the video background with an organic, morphing gaseous shader effect.
//

import SwiftUI

/// Perlin-inspired noise generator for organic turbulence
private struct NoiseGenerator {
    /// Simple hash-based pseudo-random gradient
    static func fade(_ t: Double) -> Double {
        return t * t * t * (t * (t * 6 - 15) + 10)
    }
    
    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        return a + t * (b - a)
    }
    
    /// Simplified 2D noise function with seed for animation
    static func noise2D(x: Double, y: Double, seed: Double) -> Double {
        let sx = x + seed * 0.1
        let sy = y + seed * 0.07
        
        // Multi-layer sine-based turbulence (4 octaves)
        var value: Double = 0
        var amplitude: Double = 1.0
        var frequency: Double = 1.0
        var maxValue: Double = 0
        
        for i in 0..<4 {
            let offset = Double(i) * 1.7
            let nx = sx * frequency + offset
            let ny = sy * frequency + offset * 0.6
            
            let layer = sin(nx * 2.1 + cos(ny * 1.7 + seed * 0.05)) *
                        cos(ny * 1.9 + sin(nx * 2.3 + seed * 0.03)) *
                        sin((nx + ny) * 0.8 + seed * 0.02)
            
            value += layer * amplitude
            maxValue += amplitude
            amplitude *= 0.5
            frequency *= 2.0
        }
        
        return (value / maxValue + 1.0) / 2.0 // Normalize to 0...1
    }
}

/// Full-screen turbulence canvas that renders behind all content
struct SmokeShaderBackground: View {
    /// Controls the resolution of the noise grid (lower = better perf, slightly less detail)
    private let gridStep: Int = 20
    
    /// Opacity of the turbulence overlay (10-15% transparency as specified)
    private let overlayOpacity: Double = 0.12
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 10.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let seed = time * 0.4 // Slow morphing speed
                
                let cols = Int(size.width) / gridStep + 1
                let rows = Int(size.height) / gridStep + 1
                
                for row in 0..<rows {
                    for col in 0..<cols {
                        let x = Double(col) * Double(gridStep)
                        let y = Double(row) * Double(gridStep)
                        
                        // Normalized coordinates with turbulence frequency ~0.012
                        let nx = Double(col) * 0.012
                        let ny = Double(row) * 0.012
                        
                        let noiseValue = NoiseGenerator.noise2D(x: nx, y: ny, seed: seed)
                        
                        // Smoke color palette: dark grays → warm amber tones
                        let r = 0.6 + noiseValue * 0.3
                        let g = 0.4 + noiseValue * 0.2
                        let b = 0.2 + noiseValue * 0.1
                        
                        let color = Color(
                            red: r,
                            green: g,
                            blue: b,
                            opacity: noiseValue * overlayOpacity
                        )
                        
                        let rect = CGRect(x: x, y: y, width: CGFloat(gridStep), height: CGFloat(gridStep))
                        context.fill(Path(ellipseIn: rect.insetBy(dx: -2, dy: -2)), with: .color(color))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false) // Pass-through touch inputs
        .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        LinearGradient(
            colors: [Color(red: 0.1, green: 0.05, blue: 0.05), Color(red: 0.2, green: 0.1, blue: 0.05)],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
        
        SmokeShaderBackground()
        
        Text("Content Layer")
            .foregroundStyle(.white)
            .font(.largeTitle)
    }
}
