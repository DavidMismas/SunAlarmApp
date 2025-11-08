//
//  SunAlarmAppApp.swift
//  SunAlarmApp
//
//  Created by David Mišmaš on 6. 11. 25.
//

import SwiftUI
import UserNotifications

@main
struct SunAlarmAppApp: App {
    // Attach a notification center delegate to handle action taps
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            MainView()
                .onAppear {
                    // Register notification categories (Snooze/Stop) on app launch
                    NotificationCategoryRegistrar.registerCategories()
                }
        }
    }
}

// MARK: - App Delegate for UNUserNotificationCenterDelegate

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        NotificationCategoryRegistrar.registerCategories()
        return true
    }

    // Handle action button taps
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        SunAlarmViewModel.handleNotificationAction(response: response)
        completionHandler()
    }

    // Foreground presentation behavior (optional: show banner/sound when app is in foreground)
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }
}

// MARK: - Category registration helper

enum NotificationCategoryRegistrar {
    static let categoryIdentifier = "sunAlarmCategory"
    static let snoozeActionId = "SNOOZE_5"
    static let stopActionId = "STOP"

    static func registerCategories() {
        let snooze = UNNotificationAction(identifier: snoozeActionId,
                                          title: "Snooze 5 min",
                                          options: [])
        let stop = UNNotificationAction(identifier: stopActionId,
                                        title: "Stop",
                                        options: [.destructive])

        let category = UNNotificationCategory(identifier: categoryIdentifier,
                                              actions: [snooze, stop],
                                              intentIdentifiers: [],
                                              options: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }
}

