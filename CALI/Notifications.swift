import Foundation
import SwiftUI
import UIKit
@preconcurrency import UserNotifications

struct NotificationPrefs: Codable, Equatable {
    var workoutEnabled: Bool = true
    var workoutHour: Int = 17
    var workoutMinute: Int = 30
    /// ISO weekday numbers: 1=MA, 2=TI, 3=KE, 4=TO, 5=PE, 6=LA, 7=SU
    var workoutDays: [Int] = [1, 2, 3, 4, 5, 6]
    var skipIfLoggedToday: Bool = true
    var motivationalQuotesEnabled: Bool = true
    var customMessage: String = ""

    var weeklyGoalReminderEnabled: Bool = true
    var weeklyGoalHour: Int = 18
    var weeklyGoalMinute: Int = 0

    var mealRemindersEnabled: Bool = false
    var morningHour: Int = 8
    var morningMinute: Int = 30
    var warmHour: Int = 13
    var warmMinute: Int = 0
    var eveningHour: Int = 20
    var eveningMinute: Int = 0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workoutEnabled = (try? c.decode(Bool.self, forKey: .workoutEnabled)) ?? true
        workoutHour = (try? c.decode(Int.self, forKey: .workoutHour)) ?? 17
        workoutMinute = (try? c.decode(Int.self, forKey: .workoutMinute)) ?? 30
        workoutDays = (try? c.decode([Int].self, forKey: .workoutDays)) ?? [1, 2, 3, 4, 5, 6]
        skipIfLoggedToday = (try? c.decode(Bool.self, forKey: .skipIfLoggedToday)) ?? true
        motivationalQuotesEnabled = (try? c.decode(Bool.self, forKey: .motivationalQuotesEnabled)) ?? true
        customMessage = (try? c.decode(String.self, forKey: .customMessage)) ?? ""
        weeklyGoalReminderEnabled = (try? c.decode(Bool.self, forKey: .weeklyGoalReminderEnabled)) ?? true
        weeklyGoalHour = (try? c.decode(Int.self, forKey: .weeklyGoalHour)) ?? 18
        weeklyGoalMinute = (try? c.decode(Int.self, forKey: .weeklyGoalMinute)) ?? 0
        mealRemindersEnabled = (try? c.decode(Bool.self, forKey: .mealRemindersEnabled)) ?? false
        morningHour = (try? c.decode(Int.self, forKey: .morningHour)) ?? 8
        morningMinute = (try? c.decode(Int.self, forKey: .morningMinute)) ?? 30
        warmHour = (try? c.decode(Int.self, forKey: .warmHour)) ?? 13
        warmMinute = (try? c.decode(Int.self, forKey: .warmMinute)) ?? 0
        eveningHour = (try? c.decode(Int.self, forKey: .eveningHour)) ?? 20
        eveningMinute = (try? c.decode(Int.self, forKey: .eveningMinute)) ?? 0
    }
}

enum CaliMotivation {
    static let workoutQuotes: [String] = [
        "Älä anna periksi! Yksi puhdas treeni vie taas askeleen eteenpäin 💪",
        "Älä luovuta nyt — johdonmukaisuus rakentaa voiman 🔥",
        "Keho pystyy enempään kuin mieli luulee. Älä anna periksi! 🦾",
        "Pienikin treeni voittaa nollapäivän. Laita homma rullaamaan 🎯",
        "Tänään tehdään pohja tuleville ennätyksille — älä anna periksi! ★",
        "Kurinalaisuus ratkaisee silloin kun ei huvita. Mene tekemään! 💪",
        "Sinä olet jo näin pitkällä — pidä putki elossa ja älä anna periksi! 🔥"
    ]
}

@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private let prefsKey = "cali_notification_prefs_v2"
    private let workoutPrefix = "cali-workout-"
    private let weeklyId = "cali-weekly-goal"
    private let mealPrefix = "cali-meal-"
    private let timerPrefix = "cali-timer-"

    @Published var prefs: NotificationPrefs = NotificationPrefs()
    @Published var authStatus: UNAuthorizationStatus = .notDetermined
    @Published var statusNote: String = ""

    private override init() {
        super.init()
        loadPrefs()
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        Task { await refreshAuthorizationStatus() }
    }

    private func loadPrefs() {
        if let data = UserDefaults.standard.data(forKey: prefsKey),
           let decoded = try? JSONDecoder().decode(NotificationPrefs.self, from: data) {
            prefs = decoded
        }
    }

    private func savePrefs() {
        if let data = try? JSONEncoder().encode(prefs) {
            UserDefaults.standard.set(data, forKey: prefsKey)
        }
    }

    func updatePrefs(state: CaliState, _ block: (inout NotificationPrefs) -> Void) {
        block(&prefs)
        savePrefs()
        Task {
            if anyRoutineEnabled && authStatus == .notDetermined {
                _ = await requestAuthorization()
            }
            await rescheduleAll(for: state)
        }
    }

    var anyRoutineEnabled: Bool {
        prefs.workoutEnabled || prefs.weeklyGoalReminderEnabled || prefs.mealRemindersEnabled
    }

    var authStatusLabel: String {
        switch authStatus {
        case .authorized, .provisional, .ephemeral: "Ilmoitukset sallittu ✓"
        case .denied: "Estetty iOS-asetuksissa"
        case .notDetermined: "Salli ilmoitukset"
        @unknown default: "Tuntematon tila"
        }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authStatus = settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            return granted
        } catch {
            await refreshAuthorizationStatus()
            return false
        }
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    func sendTestNotification() async {
        if authStatus == .notDetermined {
            _ = await requestAuthorization()
        }
        guard authStatus == .authorized || authStatus == .provisional else {
            statusNote = "Salli ilmoitukset iOS-asetuksista ensin."
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "CALI · Älä anna periksi! 💪"
        content.body = "Treenimuistutukset toimivat moitteettomasti tällä laitteella 🔥"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let req = UNNotificationRequest(identifier: "cali-test-\(Int(Date().timeIntervalSince1970))", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(req)
        statusNote = "Testi-ilmoitus lähetetty (saapuu 3 s kuluttua)."
    }

    // MARK: - Routine Scheduling (Workout, Weekly Goal, Meals)

    func rescheduleAll(for state: CaliState) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let oldIds = pending.map(\.identifier).filter {
            $0.hasPrefix(workoutPrefix) || $0 == weeklyId || $0.hasPrefix(mealPrefix)
        }
        if !oldIds.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: oldIds)
        }

        await refreshAuthorizationStatus()
        guard authStatus == .authorized || authStatus == .provisional else { return }

        let cal = CaliDate.cal
        let now = Date()
        let todayKey = CaliDate.iso(now)
        let todayLogged = state.days[todayKey] != nil
        let nextWorkout = state.nextRecommendedWorkout()
        let activeSkillName = state.activeSkill?.name

        // 1. Workout reminders — schedule concrete upcoming 14 days with rotating motivational quotes
        if prefs.workoutEnabled && !prefs.workoutDays.isEmpty {
            let selectedSet = Set(prefs.workoutDays)
            let quotes = CaliMotivation.workoutQuotes
            for dayOffset in 0..<14 {
                guard let targetDay = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
                let key = CaliDate.iso(targetDay)
                if dayOffset == 0 && prefs.skipIfLoggedToday && todayLogged { continue }
                let isoWd = isoWeekday(for: targetDay)
                guard selectedSet.contains(isoWd) else { continue }

                var comps = cal.dateComponents([.year, .month, .day], from: targetDay)
                comps.hour = prefs.workoutHour
                comps.minute = prefs.workoutMinute
                comps.second = 0

                guard let fireDate = cal.date(from: comps), fireDate > now.addingTimeInterval(5) else { continue }

                let content = UNMutableNotificationContent()
                content.title = "CALI · Treeniaika (\(nextWorkout.label))"
                let custom = prefs.customMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                if !custom.isEmpty {
                    content.body = custom
                } else if prefs.motivationalQuotesEnabled {
                    let quote = quotes[(cal.ordinality(of: .day, in: .year, for: targetDay) ?? dayOffset) % quotes.count]
                    if let sk = activeSkillName, !sk.isEmpty {
                        content.body = "\(quote) (\(nextWorkout.label) · \(sk))"
                    } else {
                        content.body = "\(quote) (\(nextWorkout.label))"
                    }
                } else if let sk = activeSkillName, !sk.isEmpty {
                    content.body = "Seuraava treeni: \(nextWorkout.label) · Tavoite: \(sk) 🎯"
                } else {
                    content.body = "Seuraava treeni: \(nextWorkout.label) — pidä hyvä rytmi yllä! 💪"
                }
                content.sound = .default

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "\(workoutPrefix)\(key)", content: content, trigger: trigger)
                try? await center.add(req)
            }
        }

        // 2. Weekly goal check-in (Sunday evening if weekly goal not yet reached)
        if prefs.weeklyGoalReminderEnabled {
            let mon = CaliDate.startOfWeekMonday(now)
            let wkDone = (0..<7).reduce(0) { acc, i in
                guard let d = cal.date(byAdding: .day, value: i, to: mon),
                      let e = state.days[CaliDate.iso(d)],
                      e.workoutType.isDone else { return acc }
                return acc + 1
            }
            let goal = max(1, state.settings.weeklyGoal)
            if wkDone < goal, let sunday = cal.date(byAdding: .day, value: 6, to: mon) {
                var comps = cal.dateComponents([.year, .month, .day], from: sunday)
                comps.hour = prefs.weeklyGoalHour
                comps.minute = prefs.weeklyGoalMinute
                comps.second = 0
                if let fireDate = cal.date(from: comps), fireDate > now.addingTimeInterval(5) {
                    let remaining = goal - wkDone
                    let content = UNMutableNotificationContent()
                    content.title = "CALI · Älä anna periksi! (\(wkDone)/\(goal) vko)"
                    content.body = remaining == 1
                        ? "Vielä 1 treeni viikkotavoitteeseen — käy hakemassa se! 🔥"
                        : "Viikossa tehty \(wkDone)/\(goal) treeniä. Napataan hyvä lopetus viikolle! 💪"
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                    let req = UNNotificationRequest(identifier: weeklyId, content: content, trigger: trigger)
                    try? await center.add(req)
                }
            }
        }

        // 3. Meal reminders (daily repeating)
        if prefs.mealRemindersEnabled {
            let slots: [(String, String, String, Int, Int)] = [
                ("morning", "🍳 Aamupala & proteiini", "Muista aamun polttoaine ja vesi 💧", prefs.morningHour, prefs.morningMinute),
                ("warm", "🍗 Lämmin ateria", "Proteiini + hiilarit kuntoon treeniä varten 💪", prefs.warmHour, prefs.warmMinute),
                ("evening", "🌙 Iltapala & palautuminen", "Proteiinia ja hyviä rasvoja yön palautumiseen 😴", prefs.eveningHour, prefs.eveningMinute)
            ]
            for (id, title, body, h, m) in slots {
                var comps = DateComponents()
                comps.hour = h
                comps.minute = m
                let content = UNMutableNotificationContent()
                content.title = "CALI · \(title)"
                content.body = body
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                let req = UNNotificationRequest(identifier: "\(mealPrefix)\(id)", content: content, trigger: trigger)
                try? await center.add(req)
            }
        }
    }

    // MARK: - Timer Background Notifications (with custom CALI .wav sound!)

    func scheduleTimerNotification(
        id: String,
        title: String,
        body: String,
        seconds: TimeInterval,
        soundKind: CalmSoundKind
    ) {
        guard seconds > 0.8 else { return }
        CalmSoundEngine.shared.ensureNotificationSoundFiles()
        let prefix = timerPrefix
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.interruptionLevel = .timeSensitive
            if soundKind == .silent {
                content.sound = nil
            } else if let fname = soundKind.notificationSoundFilename {
                content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: fname))
            } else {
                content.sound = .default
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
            let req = UNNotificationRequest(identifier: prefix + id, content: content, trigger: trigger)
            center.add(req)
        }
    }

    func postImmediateTimerBanner(id: String, title: String, body: String) {
        let prefix = timerPrefix
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.interruptionLevel = .timeSensitive
            content.sound = nil // Sound already played by CalmSoundEngine via background audio session
            let req = UNNotificationRequest(identifier: prefix + "live-" + id, content: content, trigger: nil)
            center.add(req)
        }
    }

    func cancelTimerNotification(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [timerPrefix + id])
    }

    func cancelTimerNotifications() {
        let prefix = timerPrefix
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            if !ids.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: ids)
            }
        }
    }

    // MARK: - Helpers & Delegate

    private func isoWeekday(for date: Date) -> Int {
        let wd = CaliDate.cal.component(.weekday, from: date)
        return wd == 1 ? 7 : wd - 1
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if notification.request.identifier.hasPrefix("cali-timer-") {
            completionHandler([.banner])
        } else {
            completionHandler([.banner, .sound])
        }
    }
}
