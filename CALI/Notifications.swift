import AudioToolbox
import Foundation
import SwiftUI
import UIKit
@preconcurrency import UserNotifications

extension Notification.Name {
    static let caliOpenTodayEditor = Notification.Name("caliOpenTodayEditor")
}

enum NotificationSoundChoice: String, CaseIterable, Identifiable, Codable {
    case system = "system"
    case chime = "chime"
    case gong = "gong"
    case bowl = "bowl"
    case bell = "bell"
    case wood = "wood"
    case triple = "triple"
    case beep = "beep"
    case retroWatch = "retrowatch"
    case boxingBell = "boxingbell"
    case classicAlarm = "alarm"
    case silent = "silent"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: "📱 iOS oletusääni"
        case .chime: "🔔 Rauhallinen sointu"
        case .gong: "🌊 Pehmeä gong"
        case .bowl: "🎐 Tiibetin malja"
        case .bell: "🛎️ Kuntosalikello"
        case .wood: "🪵 Marimba / Puupalkki"
        case .triple: "🎵 Kolmoissignaali"
        case .beep: "⚡ Selkeä merkkiääni"
        case .retroWatch: "⌚ Retro digitaalikello"
        case .boxingBell: "🥊 Nyrkkeilykello (Ding-Ding)"
        case .classicAlarm: "⏰ Klassinen herätyspiippi"
        case .silent: "🔇 Hiljainen"
        }
    }

    var calmKind: CalmSoundKind? {
        switch self {
        case .system: nil
        case .chime: .chime
        case .gong: .gong
        case .bowl: .bowl
        case .bell: .bell
        case .wood: .wood
        case .triple: .triple
        case .beep: .beep
        case .retroWatch: .retroWatch
        case .boxingBell: .boxingBell
        case .classicAlarm: .classicAlarm
        case .silent: .silent
        }
    }

    var unSound: UNNotificationSound? {
        switch self {
        case .system:
            return .default
        case .silent:
            return nil
        default:
            if let fname = calmKind?.notificationSoundFilename {
                return UNNotificationSound(named: UNNotificationSoundName(rawValue: fname))
            }
            return .default
        }
    }

    func playPreview() {
        switch self {
        case .system:
            DispatchQueue.main.async {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            AudioServicesPlaySystemSound(1007)
        case .silent:
            DispatchQueue.main.async {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        default:
            if let kind = calmKind {
                CalmSoundEngine.shared.play(kind, volume: 80)
            }
        }
    }
}

struct DayScheduleTime: Codable, Equatable {
    var hour: Int
    var minute: Int
}

struct NotificationPrefs: Codable, Equatable {
    var workoutEnabled: Bool = true
    var workoutHour: Int = 17
    var workoutMinute: Int = 30
    /// ISO weekday numbers: 1=MA, 2=TI, 3=KE, 4=TO, 5=PE, 6=LA, 7=SU
    var workoutDays: [Int] = [1, 2, 3, 4, 5, 6]
    var perDayScheduleEnabled: Bool = false
    /// Keyed by ISO weekday string ("1".."7") for clean JSON encoding
    var perDayTimes: [String: DayScheduleTime] = [:]
    var skipIfLoggedToday: Bool = true
    var motivationalQuotesEnabled: Bool = true
    var customMessage: String = ""

    var soundChoice: NotificationSoundChoice = .system
    /// Snooze duration in minutes: 0 = off, 5 / 10 / 15 / 30 / 60
    var snoozeMinutes: Int = 10
    /// Optional automatic follow-up workout reminder after `snoozeMinutes` if not logged yet
    var autoSnoozeRepeat: Bool = false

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
        perDayScheduleEnabled = (try? c.decode(Bool.self, forKey: .perDayScheduleEnabled)) ?? false
        perDayTimes = (try? c.decode([String: DayScheduleTime].self, forKey: .perDayTimes)) ?? [:]
        skipIfLoggedToday = (try? c.decode(Bool.self, forKey: .skipIfLoggedToday)) ?? true
        motivationalQuotesEnabled = (try? c.decode(Bool.self, forKey: .motivationalQuotesEnabled)) ?? true
        customMessage = (try? c.decode(String.self, forKey: .customMessage)) ?? ""
        soundChoice = (try? c.decode(NotificationSoundChoice.self, forKey: .soundChoice)) ?? .system
        snoozeMinutes = (try? c.decode(Int.self, forKey: .snoozeMinutes)) ?? 10
        autoSnoozeRepeat = (try? c.decode(Bool.self, forKey: .autoSnoozeRepeat)) ?? false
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

    func workoutTime(for isoWeekday: Int) -> (hour: Int, minute: Int) {
        if perDayScheduleEnabled, let custom = perDayTimes[String(isoWeekday)] {
            return (custom.hour, custom.minute)
        }
        return (workoutHour, workoutMinute)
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
        "Sinä olet jo näin pitkällä — pidä putki elossa äläkä anna periksi! 🔥"
    ]

    static let quickPresets: [(label: String, text: String)] = [
        ("Vaihtuva", ""),
        ("Älä anna periksi! 💪", "Älä anna periksi! Yksi puhdas treeni vie taas eteenpäin 💪"),
        ("Nyt treenaamaan 🔥", "Nyt treenaamaan — johdonmukaisuus rakentaa voiman 🔥"),
        ("Pienikin riittää 🎯", "Pienikin treeni voittaa nollapäivän. Aloita nyt! 🎯"),
        ("Pidä putki elossa 🦾", "Pidä putki elossa äläkä anna periksi! 🦾")
    ]

    static let snoozeOptions: [(minutes: Int, shortLabel: String)] = [
        (0, "Pois"),
        (5, "5 min"),
        (10, "10 min"),
        (15, "15 min"),
        (30, "30 min"),
        (60, "60 min")
    ]

    static func secondarySnoozeMinutes(for primary: Int) -> Int {
        switch primary {
        case 5: return 15
        case 10: return 30
        case 15: return 30
        case 30: return 60
        case 60: return 15
        default: return 30
        }
    }
}

@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    nonisolated static let reminderCategoryId = "CALI_REMINDER"
    nonisolated static let snoozeActionPrefix = "CALI_SNOOZE_"
    nonisolated static let logTodayActionId = "CALI_LOG_TODAY"

    private let prefsKey = "cali_notification_prefs_v2"
    private let workoutPrefix = "cali-workout-"
    private let workoutAutoSnoozePrefix = "cali-workout-autosnooze-"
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
        registerCategories()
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

    func registerCategories() {
        var actions: [UNNotificationAction] = []
        if prefs.snoozeMinutes > 0 {
            let primary = prefs.snoozeMinutes
            let secondary = CaliMotivation.secondarySnoozeMinutes(for: primary)
            actions.append(
                UNNotificationAction(
                    identifier: "\(Self.snoozeActionPrefix)\(primary)",
                    title: "⏰ Torkuta \(primary) min",
                    options: []
                )
            )
            actions.append(
                UNNotificationAction(
                    identifier: "\(Self.snoozeActionPrefix)\(secondary)",
                    title: "⏰ Torkuta \(secondary) min",
                    options: []
                )
            )
        }
        actions.append(
            UNNotificationAction(
                identifier: Self.logTodayActionId,
                title: "✅ Kirjaa treeni",
                options: [.foreground]
            )
        )

        let category = UNNotificationCategory(
            identifier: Self.reminderCategoryId,
            actions: actions,
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func updatePrefs(state: CaliState, _ block: (inout NotificationPrefs) -> Void) {
        block(&prefs)
        savePrefs()
        registerCategories()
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

    func resolvedWorkoutBody(for state: CaliState, dayOrdinal: Int? = nil, customOverride: String? = nil) -> String {
        let nextWorkout = state.nextRecommendedWorkout()
        let activeSkillName = state.activeSkill?.name
        let custom = (customOverride ?? prefs.customMessage).trimmingCharacters(in: .whitespacesAndNewlines)

        if !custom.isEmpty {
            return custom
        }
        if prefs.motivationalQuotesEnabled {
            let quotes = CaliMotivation.workoutQuotes
            let ord = dayOrdinal ?? (CaliDate.cal.ordinality(of: .day, in: .year, for: Date()) ?? 0)
            let quote = quotes[abs(ord) % quotes.count]
            if let sk = activeSkillName, !sk.isEmpty {
                return "\(quote) (\(nextWorkout.label) · \(sk))"
            }
            return "\(quote) (\(nextWorkout.label))"
        }
        if let sk = activeSkillName, !sk.isEmpty {
            return "Seuraava treeni: \(nextWorkout.label) · Tavoite: \(sk) 🎯"
        }
        return "Seuraava treeni: \(nextWorkout.label) — pidä hyvä rytmi yllä! 💪"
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
            registerCategories()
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

    func sendTestNotification(for state: CaliState) async {
        if authStatus == .notDetermined {
            _ = await requestAuthorization()
        }
        guard authStatus == .authorized || authStatus == .provisional else {
            statusNote = "Salli ilmoitukset iOS-asetuksista ensin."
            return
        }
        CalmSoundEngine.shared.ensureNotificationSoundFiles()
        registerCategories()

        let nextWorkout = state.nextRecommendedWorkout()
        let content = UNMutableNotificationContent()
        content.title = "CALI · Treeniaika (\(nextWorkout.label))"
        content.body = resolvedWorkoutBody(for: state)
        content.sound = prefs.soundChoice.unSound
        content.categoryIdentifier = Self.reminderCategoryId
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["soundChoice": prefs.soundChoice.rawValue]

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let req = UNNotificationRequest(identifier: "cali-test-\(Int(Date().timeIntervalSince1970))", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(req)

        if prefs.snoozeMinutes > 0 {
            statusNote = "Testi lähetetty (3 s) · ääni: \(prefs.soundChoice.label) · paina ilmoitusta pitkään torkuttaaksesi."
        } else {
            statusNote = "Testi lähetetty (3 s) · ääni: \(prefs.soundChoice.label)."
        }
    }

    // MARK: - Routine Scheduling (Workout, Weekly Goal, Meals)

    func rescheduleAll(for state: CaliState) async {
        CalmSoundEngine.shared.ensureNotificationSoundFiles()
        registerCategories()

        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let oldIds = pending.map(\.identifier).filter {
            $0.hasPrefix(workoutPrefix)
                || $0.hasPrefix(workoutAutoSnoozePrefix)
                || $0 == weeklyId
                || $0.hasPrefix(mealPrefix)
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
        let chosenSound = prefs.soundChoice.unSound
        let soundUserInfo: [AnyHashable: Any] = ["soundChoice": prefs.soundChoice.rawValue]

        // 1. Workout reminders — schedule concrete upcoming 14 days with custom or rotating motivational text
        if prefs.workoutEnabled && !prefs.workoutDays.isEmpty {
            let selectedSet = Set(prefs.workoutDays)
            for dayOffset in 0..<14 {
                guard let targetDay = cal.date(byAdding: .day, value: dayOffset, to: now) else { continue }
                let key = CaliDate.iso(targetDay)
                if dayOffset == 0 && prefs.skipIfLoggedToday && todayLogged { continue }
                let isoWd = isoWeekday(for: targetDay)
                guard selectedSet.contains(isoWd) else { continue }

                let dayTime = prefs.workoutTime(for: isoWd)
                var comps = cal.dateComponents([.year, .month, .day], from: targetDay)
                comps.hour = dayTime.hour
                comps.minute = dayTime.minute
                comps.second = 0

                guard let fireDate = cal.date(from: comps), fireDate > now.addingTimeInterval(5) else { continue }

                let ord = cal.ordinality(of: .day, in: .year, for: targetDay) ?? dayOffset
                let bodyText = resolvedWorkoutBody(for: state, dayOrdinal: ord)

                let content = UNMutableNotificationContent()
                content.title = "CALI · Treeniaika (\(nextWorkout.label))"
                content.body = bodyText
                content.sound = chosenSound
                content.categoryIdentifier = Self.reminderCategoryId
                content.userInfo = soundUserInfo

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "\(workoutPrefix)\(key)", content: content, trigger: trigger)
                try? await center.add(req)

                // Optional automatic follow-up snooze reminder (cancelled automatically once workout is logged)
                if prefs.autoSnoozeRepeat && prefs.snoozeMinutes > 0 {
                    let followUpDate = fireDate.addingTimeInterval(TimeInterval(prefs.snoozeMinutes * 60))
                    if followUpDate > now.addingTimeInterval(10) {
                        let followComps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: followUpDate)
                        let followContent = UNMutableNotificationContent()
                        followContent.title = "⏰ CALI · Vielä ehtii (\(nextWorkout.label))"
                        followContent.body = bodyText
                        followContent.sound = chosenSound
                        followContent.categoryIdentifier = Self.reminderCategoryId
                        followContent.userInfo = soundUserInfo

                        let followTrigger = UNCalendarNotificationTrigger(dateMatching: followComps, repeats: false)
                        let followReq = UNNotificationRequest(
                            identifier: "\(workoutAutoSnoozePrefix)\(key)",
                            content: followContent,
                            trigger: followTrigger
                        )
                        try? await center.add(followReq)
                    }
                }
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
                    content.sound = chosenSound
                    content.categoryIdentifier = Self.reminderCategoryId
                    content.userInfo = soundUserInfo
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
                content.sound = chosenSound
                content.categoryIdentifier = Self.reminderCategoryId
                content.userInfo = soundUserInfo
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
        } else if notification.request.content.sound == nil {
            completionHandler([.banner, .list])
        } else {
            completionHandler([.banner, .list, .sound])
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let actionId = response.actionIdentifier
        let orig = response.notification.request.content
        let title = orig.title
        let body = orig.body
        let categoryId = orig.categoryIdentifier
        let soundRaw = orig.userInfo["soundChoice"] as? String

        if actionId.hasPrefix(Self.snoozeActionPrefix),
           let mins = Int(actionId.replacingOccurrences(of: Self.snoozeActionPrefix, with: "")),
           mins > 0 {
            let snoozeContent = UNMutableNotificationContent()
            snoozeContent.title = title.hasPrefix("⏰ ") ? title : "⏰ \(title)"
            snoozeContent.body = body
            snoozeContent.categoryIdentifier = categoryId.isEmpty ? Self.reminderCategoryId : categoryId
            snoozeContent.interruptionLevel = .timeSensitive
            if let raw = soundRaw, let choice = NotificationSoundChoice(rawValue: raw) {
                snoozeContent.sound = choice.unSound
                snoozeContent.userInfo = ["soundChoice": raw, "snoozedMinutes": mins]
            } else {
                snoozeContent.sound = orig.sound ?? .default
                snoozeContent.userInfo = ["snoozedMinutes": mins]
            }

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(mins * 60), repeats: false)
            let req = UNNotificationRequest(
                identifier: "cali-snooze-\(Int(Date().timeIntervalSince1970))",
                content: snoozeContent,
                trigger: trigger
            )
            center.add(req) { _ in
                Task { @MainActor in
                    NotificationManager.shared.statusNote = "Torkutettu \(mins) min ⏰"
                }
                completionHandler()
            }
            return
        }

        if actionId == Self.logTodayActionId {
            Task { @MainActor in
                NotificationCenter.default.post(name: .caliOpenTodayEditor, object: nil)
            }
        }

        completionHandler()
    }
}
