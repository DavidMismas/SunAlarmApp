//
//  SunAlarmView.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 6. 11. 25.
//

import SwiftUI
import Combine

struct MainView: View {
    @StateObject var viewModel: SunAlarmViewModel

    // Default initializer keeps current behavior
    init() {
        _viewModel = StateObject(wrappedValue: SunAlarmViewModel())
    }

    // Injectable initializer for previews/tests
    init(viewModel: SunAlarmViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    // Countdown timer (minute-based)
    @State private var now: Date = Date()
    @State private var minuteTicker: AnyCancellable?

    
    var body: some View {
        ZStack {
            
            LinearGradient(colors: [.lightYellow, .blue, .mainDark, .darkZero], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
            
           
                VStack(spacing: 30) {
                    HStack {
                        Image(systemName: "sun.max")
                            .font(.system(size: 30))
                            .foregroundStyle(Color.white)
                            .symbolEffect(.bounce)
                            .padding(.horizontal)
                        
                        Spacer()
                        
                        Text("Sunraise")
                            .font(.largeTitle)
                            .foregroundStyle(Color.mainDark)
                            .bold()
                        
                        Spacer()
                            
                        Image(systemName: "sun.max")
                            .font(.system(size: 30))
                            .foregroundStyle(Color.white)
                            .symbolEffect(.bounce)
                            .padding(.horizontal)
                    }
             
                // Countdown Ring
                if let next = viewModel.nextSunrise {
                    CountdownRing(previous: viewModel.previousSunrise, next: next, now: now)
                        .frame(width: 150, height: 150)
                        .padding(.top, 8)
                        .foregroundStyle(Color.fontMain)
                }
                
                // Dynamic day label (today/tomorrow/weekday)
                Text(dayLabel(for: viewModel.nextSunrise, now: now))
                    .font(.headline)
                    .foregroundStyle(Color.fontMain.opacity(0.75))
                
                Text(viewModel.sunriseTime)
                    .font(.system(size: 60, weight: .bold))
                    .foregroundStyle(Color.fontMain)
                
                VStack(spacing: 12) {
                    Text("Offset: \(viewModel.offset) min")
                        .foregroundStyle(Color.fontMain)
                    Stepper("", value: $viewModel.offset, in: -60...60, step: 5)
                        .labelsHidden()
                        .foregroundStyle(Color.fontMain)
                        .glassEffect()
                }
                
                // Full-width row: "Notification Sound" on the left, menu picker on the right
                HStack {
                    Text("Notification Sound")
                        .font(.headline)
                        .foregroundStyle(Color.fontMain)
                    
                    Spacer()
                    
                    Picker("", selection: $viewModel.selectedSoundID) {
                        ForEach(viewModel.availableSounds) { option in
                            Text(option.displayName).tag(option.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.fontMain)
                    .labelsHidden()
                    .glassEffect()
                }
                .padding(.horizontal)
                
                HStack {
                    VStack{
                        Text("Daylight time")
                        Text(viewModel.formattedDaylight)
                    }.foregroundStyle(Color.fontMain.opacity(0.4))
                    Spacer()
                    
                    VStack{
                        Text("Night time")
                        Text(viewModel.formattedNight)
                    }.foregroundStyle(Color.gray.opacity(0.4))
                }
                .padding()
                
                
                Spacer()
                
                Button(action: { viewModel.toggleAlarm() }) {
                    Text(viewModel.isAlarmSet ? "Cancel Alarm" : "Set Alarm")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.white)
                        .padding()
                        .background(viewModel.isAlarmSet ? Color.buttonRed : Color.buttonBlue)
                        .clipShape(Capsule())
                        .glassEffect()
                       
                }
                .padding(.horizontal)
                
                
            }
            .padding()
            .onAppear {
                viewModel.refreshSunrise()
                startMinuteTicker()
            }
            .onDisappear {
                stopMinuteTicker()
            }
        }
        
    }
    
    private func startMinuteTicker() {
        // Align to the next minute boundary for clean minute updates
        let calendar = Calendar.current
        let now = Date()
        let nextMinute = calendar.nextDate(after: now, matching: DateComponents(second: 0), matchingPolicy: .nextTimePreservingSmallerComponents) ?? now.addingTimeInterval(60)
        let initialDelay = nextMinute.timeIntervalSince(now)
        
        // Fire once at the next minute, then every 60 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + initialDelay) {
            self.now = Date()
            self.minuteTicker = Timer.publish(every: 60, on: .main, in: .common)
                .autoconnect()
                .sink { _ in
                    self.now = Date()
                }
        }
    }
    
    private func stopMinuteTicker() {
        minuteTicker?.cancel()
        minuteTicker = nil
    }
    
    private func dayLabel(for nextSunrise: Date?, now: Date) -> String {
        guard let next = nextSunrise else { return "Next sunrise" }
        let calendar = Calendar.current
        if calendar.isDate(next, inSameDayAs: now) {
            return "Sunrise today"
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
           calendar.isDate(next, inSameDayAs: tomorrow) {
            return "Sunrise tomorrow"
        }
        // Fallback: show weekday name for clarity
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.setLocalizedDateFormatFromTemplate("EEEE") // full weekday name
        let weekday = formatter.string(from: next)
        return "Sunrise on \(weekday)"
    }
}

#Preview("SunAlarmView - Mocked") {
    MainView(viewModel: MockSunAlarmViewModel())
        .environment(\.colorScheme, .light)
}

#Preview("SunAlarmView - Dark Large Text") {
    MainView(viewModel: MockSunAlarmViewModel(sunriseTime: "07:12", offset: 15, isAlarmSet: true, selectedSoundID: "chime"))
        .environment(\.colorScheme, .dark)
        .environment(\.sizeCategory, .accessibilityExtraLarge)
}

// A lightweight mock that doesn’t touch location/notifications
@MainActor
final class MockSunAlarmViewModel: SunAlarmViewModel {
    init(sunriseTime: String = "06:45",
         offset: Int = 0,
         isAlarmSet: Bool = false,
         selectedSoundID: String = "default") {
        super.init()
        // Stop any real behaviors from base init
        // Override published values with mock data
        self.sunriseTime = sunriseTime
        self.offset = offset
        self.isAlarmSet = isAlarmSet
        self.selectedSoundID = selectedSoundID
        
        // Provide deterministic countdown dates for previews
        let calendar = Calendar.current
        let now = Date()
        let next = calendar.date(byAdding: .hour, value: 3, to: now)! // 3 hours from now
        let prev = calendar.date(byAdding: .day, value: -1, to: next)! // yesterday same time (approx)
        self.nextSunrise = next
        self.previousSunrise = prev
    }

    // Prevent real side effects in previews
    override func refreshSunrise() { /* no-op for previews */ }
    override func toggleAlarm() { isAlarmSet.toggle() }
}
