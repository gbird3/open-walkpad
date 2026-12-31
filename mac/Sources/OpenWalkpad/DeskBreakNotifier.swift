import Foundation
import UserNotifications

enum DeskBreakNotifier {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func notify() {
        let content = UNMutableNotificationContent()
        content.title = "Desk break"
        content.body = "Stand up or start a short walk."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "desk-break-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
