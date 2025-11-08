//
//  SunAlarmViewModel.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 6. 11. 25.
//

import SwiftUI
import Combine
import CoreLocation
import UserNotifications

@MainActor
class SunAlarmViewModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var sunriseTime: String = "--:--" {
        didSet {
            // If an alarm is active, keep it aligned with any recalculated sunrise.
            if isAlarmSet {
                rescheduleAlarmIfNeeded()
            }
        }
    }
    @Published var offset: Int = 0 {
        didSet {
            // If user changes offset while alarm is set, update scheduled alarm.
            if isAlarmSet {
                rescheduleAlarmIfNeeded()
            }
        }
    }
    @Published var isAlarmSet = false

    // Countdown support
    @Published var nextSunrise: Date?
    @Published var previousSunrise: Date?
    
    // MARK: - Today solar times and durations
    
    @Published var todaySunrise: Date?
    @Published var todaySunset: Date?
    @Published var daylightDuration: TimeInterval?
    @Published var nightDuration: TimeInterval?
    
    // Formatted strings for the UI
    @Published var formattedDaylight: String = "--:--"
    @Published var formattedNight: String = "--:--"
    
    // MARK: - Sound selection
    
    struct SoundOption: Identifiable, Hashable {
        let id: String         // unique key
        let displayName: String
        let fileName: String?  // nil means system default
    }
    
    // Expose a few options. Add the audio files to your target bundle.
    // fileName should match the resource name including extension.
    let availableSounds: [SoundOption] = [
        SoundOption(id: "default", displayName: "System Default", fileName: nil),
        SoundOption(id: "chime", displayName: "Chime", fileName: "Chime.caf"),
        SoundOption(id: "beacon", displayName: "Beacon", fileName: "Beacon.caf"),
        SoundOption(id: "signal", displayName: "Signal", fileName: "Signal.caf")
    ]
    
    @Published var selectedSoundID: String = "default" {
        didSet {
            // If an alarm is active and the sound changes, reschedule so the new sound applies.
            if isAlarmSet {
                rescheduleAlarmIfNeeded()
            }
        }
    }
    
    private let locationManager = CLLocationManager()
    private var currentLocation: CLLocation?
    private var refreshTimer: AnyCancellable?
    
    // Track last scheduled alarm date to avoid unnecessary rescheduling
    private var lastScheduledAlarmDate: Date?
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        requestNotificationPermission()
        // Start periodic refresh
        startAutoRefresh()
        // Also do an immediate fetch on startup
        refreshSunrise()
    }
    
    deinit {
        // deinit is nonisolated by default; cancel timer directly without calling a @MainActor method.
        refreshTimer?.cancel()
        refreshTimer = nil
    }
    
    func refreshSunrise() {
        locationManager.requestLocation()
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else { return }
        currentLocation = location
        calculateSolarTimes()
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error:", error.localizedDescription)
    }
    
    // MARK: - Solar Calculations (Sunrise/Sunset, Durations)
    
    private func calculateSolarTimes() {
        guard let location = currentLocation else { return }
        let now = Date()
        let tz = TimeZone.current
        let calendar = Calendar.current
        
        func sunrise(on date: Date) -> Date? {
            SunCalculator.sunrise(for: date,
                                  latitude: location.coordinate.latitude,
                                  longitude: location.coordinate.longitude,
                                  timeZone: tz)
        }
        func sunset(on date: Date) -> Date? {
            SunCalculator.sunset(for: date,
                                 latitude: location.coordinate.latitude,
                                 longitude: location.coordinate.longitude,
                                 timeZone: tz)
        }
        
        let today = now
        
        // Today’s sunrise and sunset
        let sRise = sunrise(on: today)
        let sSet = sunset(on: today)
        todaySunrise = sRise
        todaySunset = sSet
        
        // Daylight duration (if both are available and sunrise < sunset)
        if let sr = sRise, let ss = sSet, ss > sr {
            let daylight = ss.timeIntervalSince(sr)
            daylightDuration = daylight
            formattedDaylight = formatDuration(daylight)
        } else {
            daylightDuration = nil
            formattedDaylight = "--:--"
        }
        
        // Night duration: time between today’s sunset and tomorrow’s sunrise
        if let ss = sSet,
           let tomorrow = calendar.date(byAdding: .day, value: 1, to: today),
           let nextSunrise = sunrise(on: tomorrow) {
            let night = nextSunrise.timeIntervalSince(ss)
            if night > 0 {
                nightDuration = night
                formattedNight = formatDuration(night)
            } else {
                nightDuration = nil
                formattedNight = "--:--"
            }
        } else {
            nightDuration = nil
            formattedNight = "--:--"
        }
        
        // Existing countdown logic (previous/next sunrise and sunriseTime)
        if let todaySunrise = sRise {
            if todaySunrise > now {
                sunriseTime = formatTime(todaySunrise)
                nextSunrise = todaySunrise
                if let yesterday = calendar.date(byAdding: .day, value: -1, to: today) {
                    previousSunrise = sunrise(on: yesterday)
                } else {
                    previousSunrise = nil
                }
            } else {
                if let tomorrow = calendar.date(byAdding: .day, value: 1, to: today),
                   let tomorrowSunrise = sunrise(on: tomorrow) {
                    sunriseTime = formatTime(tomorrowSunrise)
                    nextSunrise = tomorrowSunrise
                    previousSunrise = todaySunrise
                } else {
                    sunriseTime = formatTime(todaySunrise)
                    nextSunrise = nil
                    previousSunrise = nil
                }
            }
        } else {
            // No sunrise (extreme latitudes)
            sunriseTime = "--:--"
            nextSunrise = nil
            previousSunrise = nil
        }
    }
    
    // MARK: - Alarm Management
    
    func toggleAlarm() {
        if isAlarmSet {
            cancelAlarm()
        } else {
            setAlarm()
        }
    }
    
    private func setAlarm() {
        guard let location = currentLocation else { return }
        guard let sunriseDate = SunCalculator.sunrise(for: Date(), latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, timeZone: .current) else { return }
        
        let alarmDate = sunriseDate.addingTimeInterval(Double(offset) * 60)
        scheduleNotification(for: alarmDate)
        lastScheduledAlarmDate = alarmDate
        isAlarmSet = true
    }
    
    private func cancelAlarm() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        lastScheduledAlarmDate = nil
        isAlarmSet = false
    }
    
    private func rescheduleAlarmIfNeeded() {
        guard isAlarmSet else { return }
        guard let location = currentLocation else { return }
        guard let sunriseDate = SunCalculator.sunrise(for: Date(), latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, timeZone: .current) else { return }
        
        let newAlarmDate = sunriseDate.addingTimeInterval(Double(offset) * 60)
        
        // Avoid redundant rescheduling if the date hasn't materially changed (within 30 seconds)
        if let last = lastScheduledAlarmDate, abs(newAlarmDate.timeIntervalSince(last)) < 30 {
            // Even if time is the same, if sound changed we still want to replace the pending request.
            if lastSoundIdentifierInPendingRequest() == selectedSoundID {
                return
            }
        }
        
        // Replace the existing pending request
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["sunAlarm"])
        scheduleNotification(for: newAlarmDate)
        lastScheduledAlarmDate = newAlarmDate
    }
    
    private func scheduleNotification(for date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "Sun Alarm"
        content.body = "The sun is up! ☀️"
        content.sound = makeNotificationSound()
        content.categoryIdentifier = NotificationCategoryRegistrar.categoryIdentifier
        
        // Store the selected sound in userInfo so we can detect changes if needed
        content.userInfo = ["soundID": selectedSoundID]
        
        let triggerDate = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)
        
        let request = UNNotificationRequest(identifier: "sunAlarm", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
    
    private func makeNotificationSound() -> UNNotificationSound {
        if let option = availableSounds.first(where: { $0.id == selectedSoundID }),
           let file = option.fileName {
            return UNNotificationSound(named: UNNotificationSoundName(file))
        } else {
            return UNNotificationSound.default
        }
    }
    
    private func lastSoundIdentifierInPendingRequest() -> String? {
        // This helper is best-effort; UNUserNotificationCenter fetch is async.
        // We keep it simple and return nil, so reschedule will happen if time changed.
        // If you want precise behavior, you could query pending requests asynchronously and compare.
        return nil
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if !granted {
                print("Notification permission denied.")
            }
        }
    }
    
    // MARK: - Auto Refresh
    
    private func startAutoRefresh(interval: TimeInterval = 30 * 60) {
        // Use Combine timer on the main run loop
        refreshTimer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.refreshSunrise()
                }
            }
    }
    
    private func stopAutoRefresh() {
        refreshTimer?.cancel()
        refreshTimer = nil
    }
    
    // MARK: - Utils
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ interval: TimeInterval) -> String {
        let totalMinutes = Int(interval.rounded() / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return String(format: "%dh %02dm", hours, minutes)
    }
}

// MARK: - Notification Action Handling

extension SunAlarmViewModel {
    // Called from AppDelegate when an action is tapped
    static func handleNotificationAction(response: UNNotificationResponse) {
        let actionId = response.actionIdentifier
        switch actionId {
        case NotificationCategoryRegistrar.snoozeActionId:
            scheduleSnooze(from: response.notification, minutes: 5)
        case NotificationCategoryRegistrar.stopActionId:
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        default:
            break
        }
    }

    private static func scheduleSnooze(from notification: UNNotification, minutes: Int) {
        let newDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        let content = UNMutableNotificationContent()
        content.title = notification.request.content.title
        content.body = notification.request.content.body
        content.sound = notification.request.content.sound
        content.categoryIdentifier = NotificationCategoryRegistrar.categoryIdentifier
        content.userInfo = notification.request.content.userInfo

        let triggerDate = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: newDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)
        let request = UNNotificationRequest(identifier: "sunAlarm", content: content, trigger: trigger)

        // Replace existing alarm with the snoozed one
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["sunAlarm"])
        UNUserNotificationCenter.current().add(request)
    }
}

