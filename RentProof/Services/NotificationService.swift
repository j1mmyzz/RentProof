import Foundation
import UserNotifications

struct NotificationService {
    func scheduleRentReminder(_ reminder: RentReminder) async throws {
        guard reminder.isEnabled else {
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rent-reminder"])
            return
        }

        let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        guard granted else { return }

        var dateComponents = DateComponents()
        dateComponents.day = max(1, reminder.dueDay - reminder.reminderDaysBefore)
        dateComponents.hour = 9
        dateComponents.minute = 0

        let content = UNMutableNotificationContent()
        content.title = "Rent is coming up"
        content.body = "Your rent is due soon. Open RentProof to check your reminder details."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "rent-reminder", content: content, trigger: trigger)
        try await UNUserNotificationCenter.current().add(request)
    }
}
