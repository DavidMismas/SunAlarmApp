//
//  CountdownRingViewModel.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 8. 11. 25.
//

import SwiftUI
import Foundation

struct CountdownRing: View {
    let previous: Date?
    let next: Date
    let now: Date
    
    private var remainingMinutes: Int {
        max(0, Int((next.timeIntervalSince(now) / 60.0).rounded(.down)))
    }
    
    private var totalInterval: TimeInterval? {
        guard let previous else { return nil }
        return next.timeIntervalSince(previous)
    }
    
    private var elapsed: TimeInterval? {
        guard let previous else { return nil }
        return max(0, now.timeIntervalSince(previous))
    }
    
    private var progress: Double {
        // 0.0 at previous sunrise, 1.0 at next sunrise
        guard let total = totalInterval, total > 0, let elapsed = elapsed else {
            // Fallback: if no previous is available, show inverse of remaining within 24h window
            let remaining = next.timeIntervalSince(now)
            let day: TimeInterval = 24 * 60 * 60
            let clamped = max(0, min(day, remaining))
            return 1.0 - (clamped / day)
        }
        return min(1.0, max(0.0, elapsed / total))
    }
    
    private var timeText: String {
        if remainingMinutes >= 60 {
            let hours = remainingMinutes / 60
            let minutes = remainingMinutes % 60
            return "\(hours)h \(minutes)m"
        } else {
            return "\(remainingMinutes)m"
        }
    }
    
    private var isBeforeSunrise: Bool {
        now < next
    }
    
    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 14)
            
            // Progress ring
            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(AngularGradient(gradient: Gradient(colors: [.yellow, .orange]),
                                        center: .center),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.4), value: progress)
            
            VStack(spacing: 8) {
                Image(systemName: isBeforeSunrise ? "sun.max.fill" : "moon.stars.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(isBeforeSunrise ? .yellow : .blue)
                Text(timeText)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(isBeforeSunrise ? "until sunrise" : "sunrise passed")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Countdown to sunrise")
        .accessibilityValue("\(timeText)")
    }
}

