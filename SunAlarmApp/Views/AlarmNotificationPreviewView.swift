//
//  AlarmNotificationPreviewView.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 7. 11. 25.
//

import SwiftUI

struct AlarmNotificationPreviewView: View {
    var title: String
    var message: String
    var timeString: String
  
    var accent: Color = .orange
    var isSnoozable: Bool = true

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                
                Spacer()
                
                VStack(spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.fontMain)
                    Text(timeString)
                        .font(.subheadline)
                        .foregroundStyle(.fontMain)
                }
                Spacer()
            }

            Text(message)
                .font(.system(size: 30))
                .foregroundStyle(.lightYellow)
                .padding(.vertical)


            HStack {
                if isSnoozable {
                    Button {
                        // Snooze action (preview only)
                    } label: {
                        Label("Snooze 5 min", systemImage: "zzz")
                            .foregroundStyle(.fontMain)
                    }
                    .buttonStyle(.bordered)
                    .glassEffect()
                }

                Spacer()

                Button {
                    // Stop action (preview only)
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(accent).glassEffect()
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [.blue, .mainDark], startPoint: .topTrailing, endPoint: .bottomLeading))
                .shadow(color: .black.opacity(0.5), radius: 12, x: 0, y: 6)
                
                
        )
        .padding()
    }
}

#Preview("Alarm Look - Light") {
    AlarmNotificationPreviewView(
        title: "Sun Alarm",
        message: "The sun is up!",
        timeString: "06:45",
        accent: .orange,
        isSnoozable: true
    )
    .environment(\.colorScheme, .light)
}

#Preview("Alarm Look - Dark") {
    AlarmNotificationPreviewView(
        title: "Sun Alarm",
        message: "Good morning! It’s sunrise.",
        timeString: "07:12",
        accent: .yellow,
        isSnoozable: false
    )
    .environment(\.colorScheme, .dark)
}

#Preview("Alarm Look - Large Text") {
    AlarmNotificationPreviewView(
        title: "Sun Alarm",
        message: "Wake up with the sun. Have a great day!",
        timeString: "05:58",
        accent: .pink,
        isSnoozable: true
    )
    .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
}
