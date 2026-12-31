import SwiftUI
import UIKit

enum TimerMode: String, CaseIterable {
    case rest = "Sarjatauko"
    case guided = "Ohjattu treeni"
    case hold = "Pito / Kello"
    case interval = "Intervalli"
}

enum IntervalPhase: String {
    case work = "TYÖ"
    case rest = "LEPO"
}

private struct TimerPrefs: Codable {
    var sound: CalmSoundKind = .chime
    var volume: Int = 75
    var countdownTicks: Bool = false
    var keepScreenAwake: Bool = true
    var customPresets: [Int] = []
    var intWork: Int = 40
    var intRest: Int = 20
    var intRounds: Int = 6
    var holdTargetSec: Int = 0
}

private struct DailySetRecord: Codable {
    var dateKey: String
    var count: Int
}

@MainActor
final class TimerController: ObservableObject {
    private let prefsKey = "cali_timer_prefs_v2"
    private let dailySetsKey = "cali_daily_sets_v1"

    @Published var mode: TimerMode = .rest
    @Published var sound: CalmSoundKind = .chime { didSet { persistPrefs(); rescheduleActiveTimerNotifications() } }
    @Published var volume: Int = 75 { didSet { persistPrefs() } }
    @Published var countdownTicks: Bool = false { didSet { persistPrefs() } }
    @Published var keepScreenAwake: Bool = true { didSet { persistPrefs(); updateIdleTimer() } }
    @Published var customPresets: [Int] = [] { didSet { persistPrefs() } }

    // Rest mode
    @Published var restDuration: TimeInterval = 120
    @Published var restRemaining: TimeInterval = 120
    @Published var restRunning: Bool = false
    @Published var completedSets: Int = 0
    private var restEndDate: Date?
    private var restLastTickSec: Int = -1

    // Hold mode
    @Published var holdElapsed: TimeInterval = 0
    @Published var holdRunning: Bool = false
    @Published var holdLaps: [TimeInterval] = []
    @Published var holdTargetSec: Int = 0 { didSet { persistPrefs() } }
    @Published var holdTargetFired: Bool = false
    private var holdStartDate: Date?

    // Interval mode
    @Published var intWork: Int = 40 { didSet { persistPrefs() } }
    @Published var intRest: Int = 20 { didSet { persistPrefs() } }
    @Published var intRounds: Int = 6 { didSet { persistPrefs() } }
    @Published var intPhase: IntervalPhase = .work
    @Published var intRound: Int = 1
    @Published var intRemaining: TimeInterval = 40
    @Published var intRunning: Bool = false
    private var intEndDate: Date?
    private var intLastTickSec: Int = -1

    private var ticker: Timer?
    private var isBootstrapping = true

    init() {
        loadPrefs()
        loadDailySets()
        intRemaining = TimeInterval(intWork)
        isBootstrapping = false
    }

    var isAnyRunning: Bool { restRunning || holdRunning || intRunning }

    var dockBadgeText: String {
        if restRunning { return "\(Int(ceil(restRemaining)))s" }
        if intRunning { return "\(Int(ceil(intRemaining)))s" }
        if holdRunning { return "\(Int(currentHoldElapsed()))s" }
        return ""
    }

    private func loadPrefs() {
        guard let data = UserDefaults.standard.data(forKey: prefsKey),
              let p = try? JSONDecoder().decode(TimerPrefs.self, from: data) else { return }
        sound = p.sound
        volume = min(100, max(0, p.volume))
        countdownTicks = p.countdownTicks
        keepScreenAwake = p.keepScreenAwake
        customPresets = Array(Set(p.customPresets.filter { $0 >= 5 && $0 <= 3599 })).sorted().prefix(8).map { $0 }
        intWork = min(600, max(5, p.intWork))
        intRest = min(600, max(5, p.intRest))
        intRounds = min(50, max(1, p.intRounds))
        holdTargetSec = min(3599, max(0, p.holdTargetSec))
    }

    private func persistPrefs() {
        guard !isBootstrapping else { return }
        let p = TimerPrefs(
            sound: sound,
            volume: volume,
            countdownTicks: countdownTicks,
            keepScreenAwake: keepScreenAwake,
            customPresets: customPresets,
            intWork: intWork,
            intRest: intRest,
            intRounds: intRounds,
            holdTargetSec: holdTargetSec
        )
        if let data = try? JSONEncoder().encode(p) {
            UserDefaults.standard.set(data, forKey: prefsKey)
        }
    }

    private func loadDailySets() {
        let today = CaliDate.iso(Date())
        if let data = UserDefaults.standard.data(forKey: dailySetsKey),
           let rec = try? JSONDecoder().decode(DailySetRecord.self, from: data),
           rec.dateKey == today {
            completedSets = rec.count
        } else {
            completedSets = 0
        }
    }

    private func saveDailySets() {
        let rec = DailySetRecord(dateKey: CaliDate.iso(Date()), count: completedSets)
        if let data = try? JSONEncoder().encode(rec) {
            UserDefaults.standard.set(data, forKey: dailySetsKey)
        }
    }

    func resetCompletedSets() {
        completedSets = 0
        saveDailySets()
    }

    func selectPreset(_ seconds: TimeInterval) {
        let clamped = min(3599, max(5, round(seconds)))
        restDuration = clamped
        restRemaining = clamped
        restRunning = false
        restEndDate = nil
        restLastTickSec = -1
        rescheduleActiveTimerNotifications()
        updateTickerAndIdle()
    }

    func saveCustomPreset(_ seconds: Int) {
        let sec = min(3599, max(5, seconds))
        selectPreset(TimeInterval(sec))
        let builtIn: Set<Int> = [30, 45, 60, 90, 120, 150, 180]
        if !builtIn.contains(sec) && !customPresets.contains(sec) {
            customPresets = Array((customPresets + [sec]).sorted().prefix(8))
        }
    }

    func removeCustomPreset(_ seconds: Int) {
        customPresets.removeAll { $0 == seconds }
    }

    func adjustRest(_ delta: TimeInterval) {
        let next = min(3599, max(5, restDuration + delta))
        restDuration = next
        if restRunning, let end = restEndDate {
            let newEnd = max(Date().addingTimeInterval(1), end.addingTimeInterval(delta))
            restEndDate = newEnd
            restRemaining = max(0, newEnd.timeIntervalSinceNow)
            rescheduleActiveTimerNotifications()
        } else {
            restRemaining = next
        }
    }

    func setHoldTarget(_ seconds: Int) {
        holdTargetSec = min(3599, max(0, seconds))
        holdTargetFired = false
        rescheduleActiveTimerNotifications()
    }

    func applyIntervalConfig(work: Int, rest: Int, rounds: Int) {
        let newWork = min(3599, max(5, work))
        let newRest = min(3599, max(5, rest))
        let newRounds = min(50, max(1, rounds))
        let wasAtFreshStart = !intRunning && intRound == 1 && intPhase == .work && abs(intRemaining - Double(intWork)) < 0.5
        intWork = newWork
        intRest = newRest
        intRounds = newRounds
        if wasAtFreshStart {
            intRemaining = Double(intWork)
        } else {
            // Live-update mid-workout without restarting from round 1
            if intRound > intRounds { intRound = intRounds }
            let phaseCap = Double(intPhase == .work ? intWork : intRest)
            if intRemaining > phaseCap {
                intRemaining = phaseCap
                if intRunning {
                    intEndDate = Date().addingTimeInterval(intRemaining)
                }
            }
        }
        rescheduleActiveTimerNotifications()
    }

    func applyIntervalPreset(work: Int, rest: Int, rounds: Int) {
        applyIntervalConfig(work: work, rest: rest, rounds: rounds)
        updateTickerAndIdle()
    }

    func resetIntervalState() {
        intRunning = false
        intEndDate = nil
        intPhase = .work
        intRound = 1
        intRemaining = TimeInterval(intWork)
        intLastTickSec = -1
    }

    func toggle() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        switch mode {
        case .rest:
            if restRunning {
                if let end = restEndDate { restRemaining = max(0, end.timeIntervalSinceNow) }
                restRunning = false
                restEndDate = nil
            } else {
                if restRemaining <= 0 { restRemaining = restDuration }
                restEndDate = Date().addingTimeInterval(restRemaining)
                restLastTickSec = -1
                restRunning = true
            }

        case .hold:
            if holdRunning {
                if let start = holdStartDate { holdElapsed += Date().timeIntervalSince(start) }
                holdRunning = false
                holdStartDate = nil
            } else {
                holdStartDate = Date()
                holdRunning = true
            }

        case .interval:
            if intRunning {
                if let end = intEndDate { intRemaining = max(0, end.timeIntervalSinceNow) }
                intRunning = false
                intEndDate = nil
            } else {
                if intRemaining <= 0 { resetIntervalState() }
                intEndDate = Date().addingTimeInterval(intRemaining)
                intLastTickSec = -1
                intRunning = true
            }
        case .guided:
            break
        }
        rescheduleActiveTimerNotifications()
        updateTickerAndIdle()
    }

    func reset() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        switch mode {
        case .rest:
            restRunning = false
            restEndDate = nil
            restLastTickSec = -1
            restRemaining = restDuration
        case .hold:
            holdRunning = false
            holdStartDate = nil
            holdElapsed = 0
            holdTargetFired = false
            holdLaps.removeAll()
        case .interval:
            resetIntervalState()
        case .guided:
            break
        }
        rescheduleActiveTimerNotifications()
        updateTickerAndIdle()
    }

    func recordLap() {
        let cur = currentHoldElapsed()
        if cur > 0 {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            holdLaps.insert(cur, at: 0)
        }
    }

    func deleteLap(at index: Int) {
        guard index >= 0 && index < holdLaps.count else { return }
        holdLaps.remove(at: index)
    }

    func currentHoldElapsed() -> TimeInterval {
        if holdRunning, let start = holdStartDate {
            return holdElapsed + Date().timeIntervalSince(start)
        }
        return holdElapsed
    }

    /// Reconciles elapsed wall-clock time if the OS suspended the app in background.
    func reconcileAfterBackground() {
        let now = Date()
        if restRunning, let end = restEndDate {
            let rem = end.timeIntervalSince(now)
            if rem <= 0 {
                restRunning = false
                restEndDate = nil
                restRemaining = 0
                restLastTickSec = -1
                loadDailySets()
                completedSets += 1
                saveDailySets()
            } else {
                restRemaining = rem
            }
        }

        if holdRunning {
            let elap = currentHoldElapsed()
            if holdTargetSec > 0 && elap >= TimeInterval(holdTargetSec) {
                holdTargetFired = true
            }
        }

        if intRunning, var end = intEndDate {
            while end <= now {
                if intPhase == .work {
                    if intRound >= intRounds {
                        intRunning = false
                        intEndDate = nil
                        intRemaining = 0
                        break
                    }
                    intPhase = .rest
                    end = end.addingTimeInterval(TimeInterval(intRest))
                } else {
                    intRound += 1
                    intPhase = .work
                    end = end.addingTimeInterval(TimeInterval(intWork))
                }
            }
            if intRunning {
                intEndDate = end
                intRemaining = max(0, end.timeIntervalSince(now))
            }
        }

        updateTickerAndIdle()
    }

    // MARK: - Fallback System Notifications (for suspended/locked state)

    private func rescheduleActiveTimerNotifications() {
        guard !isBootstrapping else { return }
        NotificationManager.shared.cancelTimerNotifications()

        if restRunning, let end = restEndDate {
            let rem = end.timeIntervalSinceNow
            if rem > 0.8 {
                NotificationManager.shared.scheduleTimerNotification(
                    id: "rest-done",
                    title: "CALI · Sarjatauko ohi",
                    body: "Aika täynnä — seuraava sarja! Älä anna periksi 💪",
                    seconds: rem,
                    soundKind: sound
                )
            }
        }

        if holdRunning, holdTargetSec > 0, !holdTargetFired {
            let rem = TimeInterval(holdTargetSec) - currentHoldElapsed()
            if rem > 0.8 {
                NotificationManager.shared.scheduleTimerNotification(
                    id: "hold-target",
                    title: "CALI · Tavoiteaika saavutettu! 🔥",
                    body: "Pito \(Self.fmtSecShort(holdTargetSec)) täynnä — pidä vielä!",
                    seconds: rem,
                    soundKind: sound
                )
            }
        }

        if intRunning, let end = intEndDate {
            var cursor = max(0.9, end.timeIntervalSinceNow)
            var phase = intPhase
            var round = intRound
            var scheduled = 0

            while scheduled < 24 {
                scheduled += 1
                if phase == .work {
                    if round >= intRounds {
                        NotificationManager.shared.scheduleTimerNotification(
                            id: "int-done",
                            title: "CALI · Intervalli valmis! 🔥",
                            body: "Kaikki \(intRounds) kierrosta suoritettu!",
                            seconds: cursor,
                            soundKind: sound
                        )
                        break
                    } else {
                        NotificationManager.shared.scheduleTimerNotification(
                            id: "int-\(scheduled)",
                            title: "CALI · Lepo (\(intRest) s)",
                            body: "Kierros \(round)/\(intRounds) tehty — hengähdä.",
                            seconds: cursor,
                            soundKind: sound
                        )
                        phase = .rest
                        cursor += TimeInterval(intRest)
                    }
                } else {
                    round += 1
                    NotificationManager.shared.scheduleTimerNotification(
                        id: "int-\(scheduled)",
                        title: "CALI · TYÖ! Kierros \(round)/\(intRounds)",
                        body: "Anna mennä (\(intWork) s) 💪",
                        seconds: cursor,
                        soundKind: sound
                    )
                    phase = .work
                    cursor += TimeInterval(intWork)
                }
            }
        }
    }

    private func updateTickerAndIdle() {
        if isAnyRunning {
            if ticker == nil {
                let t = Timer(timeInterval: 0.08, repeats: true) { [weak self] _ in
                    Task { @MainActor in self?.tick() }
                }
                RunLoop.main.add(t, forMode: .common)
                ticker = t
            }
        } else {
            ticker?.invalidate()
            ticker = nil
        }
        CalmSoundEngine.shared.setBackgroundKeepAlive(isAnyRunning)
        updateIdleTimer()
    }

    private func updateIdleTimer() {
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake && isAnyRunning
    }

    private func isAppBackgrounded() -> Bool {
        UIApplication.shared.applicationState != .active
    }

    private func tick() {
        if restRunning, let end = restEndDate {
            let rem = end.timeIntervalSinceNow
            if rem <= 0 {
                restRunning = false
                restEndDate = nil
                restRemaining = 0
                restLastTickSec = -1
                loadDailySets()
                completedSets += 1
                saveDailySets()
                NotificationManager.shared.cancelTimerNotification(id: "rest-done")
                CalmSoundEngine.shared.play(sound, volume: volume)
                if isAppBackgrounded() {
                    NotificationManager.shared.postImmediateTimerBanner(
                        id: "rest-done",
                        title: "CALI · Sarjatauko ohi",
                        body: "Aika täynnä — seuraava sarja! 💪"
                    )
                }
                updateTickerAndIdle()
            } else {
                restRemaining = rem
                if countdownTicks {
                    let secLeft = Int(ceil(rem))
                    if secLeft >= 1 && secLeft <= 3 && secLeft != restLastTickSec {
                        restLastTickSec = secLeft
                        CalmSoundEngine.shared.playTick(kind: sound, volume: volume)
                    }
                }
            }
        }

        if holdRunning {
            let elap = currentHoldElapsed()
            if holdTargetSec > 0 && !holdTargetFired && elap >= TimeInterval(holdTargetSec) {
                holdTargetFired = true
                NotificationManager.shared.cancelTimerNotification(id: "hold-target")
                CalmSoundEngine.shared.play(sound, volume: volume)
                if isAppBackgrounded() {
                    NotificationManager.shared.postImmediateTimerBanner(
                        id: "hold-target",
                        title: "CALI · Pito tavoitteessa! 🔥",
                        body: "Tavoite \(Self.fmtSecShort(holdTargetSec)) saavutettu!"
                    )
                }
            }
            objectWillChange.send()
        }

        if intRunning, let end = intEndDate {
            let rem = end.timeIntervalSinceNow
            if rem <= 0 {
                intLastTickSec = -1
                if intPhase == .work {
                    if intRound >= intRounds {
                        intRunning = false
                        intEndDate = nil
                        intRemaining = 0
                        NotificationManager.shared.cancelTimerNotifications()
                        CalmSoundEngine.shared.play(sound, volume: volume)
                        if isAppBackgrounded() {
                            NotificationManager.shared.postImmediateTimerBanner(
                                id: "int-done",
                                title: "CALI · Intervalli valmis! 🔥",
                                body: "Kaikki \(intRounds) kierrosta tehty!"
                            )
                        }
                        updateTickerAndIdle()
                        return
                    }
                    intPhase = .rest
                    intRemaining = TimeInterval(intRest)
                    intEndDate = Date().addingTimeInterval(intRemaining)
                    rescheduleActiveTimerNotifications()
                    CalmSoundEngine.shared.play(sound, volume: volume)
                    if isAppBackgrounded() {
                        NotificationManager.shared.postImmediateTimerBanner(
                            id: "int-rest-\(intRound)",
                            title: "CALI · Lepo (\(intRest) s)",
                            body: "Kierros \(intRound)/\(intRounds) tehty."
                        )
                    }
                } else {
                    intRound += 1
                    intPhase = .work
                    intRemaining = TimeInterval(intWork)
                    intEndDate = Date().addingTimeInterval(intRemaining)
                    rescheduleActiveTimerNotifications()
                    CalmSoundEngine.shared.play(sound, volume: volume)
                    if isAppBackgrounded() {
                        NotificationManager.shared.postImmediateTimerBanner(
                            id: "int-work-\(intRound)",
                            title: "CALI · TYÖ! Kierros \(intRound)/\(intRounds)",
                            body: "Anna mennä (\(intWork) s) 💪"
                        )
                    }
                }
            } else {
                intRemaining = rem
                if countdownTicks {
                    let secLeft = Int(ceil(rem))
                    if secLeft >= 1 && secLeft <= 3 && secLeft != intLastTickSec {
                        intLastTickSec = secLeft
                        CalmSoundEngine.shared.playTick(kind: sound, volume: volume)
                    }
                }
            }
        }
    }

    static func formatClock(_ sec: TimeInterval, tenths: Bool) -> String {
        let clamped = max(0, sec)
        let whole = tenths ? Int(floor(clamped)) : Int(ceil(clamped))
        let m = whole / 60
        let s = whole % 60
        if !tenths { return String(format: "%02d:%02d", m, s) }
        let t = Int(floor((clamped - floor(clamped)) * 10))
        return String(format: "%02d:%02d.%d", m, s, t)
    }

    static func fmtSecShort(_ sec: Int) -> String {
        let s = max(0, sec)
        if s < 60 { return "\(s) s" }
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct TimerView: View {
    @ObservedObject var timer: TimerController
    @EnvironmentObject var guided: GuidedWorkoutController
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @ObservedObject private var navBridge = CaliNavigationBridge.shared
    @Environment(\.horizontalSizeClass) private var sizeClass

    private let presets: [(String, TimeInterval)] = [
        ("30 s", 30), ("45 s", 45), ("1:00", 60), ("1:30", 90),
        ("2:00", 120), ("2:30", 150), ("3:00", 180)
    ]

    @State private var customMinText = "2"
    @State private var customSecText = "0"
    @State private var holdTargetMinText = "0"
    @State private var holdTargetSecText = "0"
    @State private var intWorkText = "00:40"
    @State private var intRestText = "00:20"
    @State private var intRoundsText = "6"

    private var isRegular: Bool { sizeClass == .regular }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker(L("Tila"), selection: $timer.mode) {
                    ForEach(personal.visibleTimerModes, id: \.self) { m in
                        Text(lang.t(m.rawValue)).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: isRegular ? 560 : .infinity)

                if timer.mode == .guided {
                    GuidedWorkoutPane(timer: timer)
                } else if isRegular {
                    HStack(alignment: .top, spacing: 18) {
                        clockHeroCard
                            .frame(maxWidth: 420)
                        VStack(spacing: 12) {
                            modeControls
                            audioPanel
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    clockHeroCard
                    modeControls
                    audioPanel
                }
            }
            .caliAdaptiveContainer(isRegular: isRegular)
        }
        .background(CaliTheme.bg)
        .onAppear {
            syncInputsFromController()
            let explicitlyAllowed = (navBridge.allowHiddenTimerModeOnce == timer.mode)
                || (timer.mode == .guided && guided.isSessionActive)
                || (timer.mode == .interval && timer.intRunning)
            if navBridge.allowHiddenTimerModeOnce == timer.mode {
                navBridge.allowHiddenTimerModeOnce = nil
            }
            if !explicitlyAllowed && !personal.isTimerModeVisible(timer.mode), let first = personal.visibleTimerModes.first {
                timer.mode = first
            }
        }
        .onChange(of: personal.prefs.hiddenTimerModes) { _, _ in
            if !personal.isTimerModeVisible(timer.mode), let first = personal.visibleTimerModes.first {
                timer.mode = first
            }
        }
        .onChange(of: timer.restDuration) { _, _ in syncCustomRestInputs() }
        .onChange(of: timer.holdTargetSec) { _, _ in syncHoldTargetInputs() }
        .onChange(of: timer.intWork) { _, _ in syncIntervalInputs() }
        .onChange(of: timer.intRest) { _, _ in syncIntervalInputs() }
        .onChange(of: timer.intRounds) { _, _ in syncIntervalInputs() }
    }

    private var clockHeroCard: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(CaliTheme.card2.opacity(0.45))
                    .frame(width: 236, height: 236)
                Circle()
                    .stroke(Color(red: 0.10, green: 0.11, blue: 0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: ringColor.opacity(isActive ? 0.35 : 0.1), radius: 8)
                    .animation(.linear(duration: 0.08), value: ringProgress)

                VStack(spacing: 6) {
                    Text(displayDigits)
                        .font(.system(size: 50, weight: .light, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color(red: 0.87, green: 0.90, blue: 0.94))
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 22)
                }
            }
            .frame(width: 244, height: 244)
            .padding(.top, 4)

            HStack(spacing: 38) {
                Button { timer.reset() } label: {
                    Text(lang.t("Nollaa"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .frame(width: 78, height: 78)
                        .background {
                            Circle()
                                .fill(CaliTheme.card2)
                                .overlay(Circle().fill(CaliTheme.glassSheen))
                        }
                        .overlay(Circle().strokeBorder(CaliTheme.glassRim(strong: true), lineWidth: 1))
                }

                Button { timer.toggle() } label: {
                    let accent = isActive ? CaliTheme.gold : CaliTheme.doneCircle
                    Text(primaryLabel)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isActive ? Color(red: 0.94, green: 0.80, blue: 0.46) : Color(red: 0.54, green: 0.90, blue: 0.67))
                        .frame(width: 78, height: 78)
                        .background {
                            Circle()
                                .fill(accent.opacity(0.20))
                                .overlay(Circle().fill(CaliTheme.glassSheen))
                        }
                        .overlay(Circle().strokeBorder(CaliTheme.glassRim(accent: accent, strong: true), lineWidth: 1.25))
                        .shadow(color: accent.opacity(0.22), radius: 10)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "waveform")
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.doneCircle)
                Text(lang.t("Toimii ja soi taustalla myös apin ulkopuolella"))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
            }
        }
        .frame(maxWidth: .infinity)
        .caliGlassCard(accent: isActive ? ringColor : nil, strong: isActive, padding: 18)
    }

    @ViewBuilder
    private var modeControls: some View {
        switch timer.mode {
        case .rest: restControls
        case .hold: holdControls
        case .interval: intervalControls
        case .guided: EmptyView()
        }
    }

    // MARK: - Rest Controls

    private var restControls: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 7)], spacing: 7) {
                ForEach(presets, id: \.1) { item in
                    let isSel = timer.restDuration == item.1
                    Button {
                        timer.selectPreset(item.1)
                    } label: {
                        Text(item.0)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isSel ? CaliTheme.fgStrong : CaliTheme.fgDim)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(isSel ? CaliTheme.card2 : CaliTheme.card)
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(CaliTheme.glassRim(accent: isSel ? CaliTheme.todayBlue : nil, strong: isSel), lineWidth: 1))
                    }
                }
                ForEach(timer.customPresets, id: \.self) { sec in
                    let isSel = Int(timer.restDuration) == sec
                    HStack(spacing: 4) {
                        Button {
                            timer.selectPreset(TimeInterval(sec))
                        } label: {
                            Text(TimerController.fmtSecShort(sec))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isSel ? CaliTheme.gold : CaliTheme.fgStrong)
                        }
                        Button {
                            timer.removeCustomPreset(sec)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9).padding(.horizontal, 6)
                    .background(isSel ? CaliTheme.gold.opacity(0.14) : CaliTheme.card2)
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(CaliTheme.glassRim(accent: isSel ? CaliTheme.gold : nil, strong: isSel), lineWidth: 1))
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                Text(lang.t("OMA AJAN VALINTA"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                HStack(spacing: 6) {
                    Button("−15 s") { timer.adjustRest(-15) }.buttonStyle(CaliPillButtonStyle())
                    Button("+15 s") { timer.adjustRest(15) }.buttonStyle(CaliPillButtonStyle())
                    Spacer(minLength: 4)
                    CaliKeypadTextField(
                        text: $customMinText,
                        placeholder: "2",
                        allowColon: false,
                        alignment: .center,
                        onDone: { timer.selectPreset(TimeInterval(readCustomSeconds())) }
                    )
                    .frame(width: 44, height: 32)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text("min").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                    CaliKeypadTextField(
                        text: $customSecText,
                        placeholder: "0",
                        allowColon: false,
                        alignment: .center,
                        onDone: { timer.selectPreset(TimeInterval(readCustomSeconds())) }
                    )
                    .frame(width: 44, height: 32)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text("s").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                }
                HStack(spacing: 8) {
                    Button(L("Aseta")) {
                        timer.selectPreset(TimeInterval(readCustomSeconds()))
                    }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
                    Button(L("+ Pikavalinta")) {
                        timer.saveCustomPreset(readCustomSeconds())
                    }
                    .buttonStyle(CaliPillButtonStyle())
                    Spacer()
                }
            }
            .caliGlassCard(padding: 13)

            HStack(spacing: 10) {
                Text("\(lang.t("Valmiita sarjoja tänään ajastimella")): \(timer.completedSets)")
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                if timer.completedSets > 0 {
                    Button(L("Nollaa")) { timer.resetCompletedSets() }
                        .buttonStyle(CaliPillButtonStyle())
                }
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Hold Controls

    private var holdControls: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 9) {
                Text(L("TAVOITEAIKA / HÄLYTYS PIDOSSA (VALINNAINEN)"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)

                HStack(spacing: 6) {
                    CaliKeypadTextField(
                        text: $holdTargetMinText,
                        placeholder: "0",
                        allowColon: false,
                        alignment: .center,
                        onDone: { applyHoldTargetFromInputs() }
                    )
                    .frame(width: 44, height: 32)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text("min").font(.caption2).foregroundStyle(CaliTheme.fgDim)

                    CaliKeypadTextField(
                        text: $holdTargetSecText,
                        placeholder: "0",
                        allowColon: false,
                        alignment: .center,
                        onDone: { applyHoldTargetFromInputs() }
                    )
                    .frame(width: 44, height: 32)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text("s").font(.caption2).foregroundStyle(CaliTheme.fgDim)

                    Button(L("Aseta")) {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        applyHoldTargetFromInputs()
                    }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
                    Spacer(minLength: 2)
                }

                HStack(spacing: 6) {
                    Button("30 s") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        timer.setHoldTarget(30)
                    }.buttonStyle(CaliPillButtonStyle())
                    Button("1:00") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        timer.setHoldTarget(60)
                    }.buttonStyle(CaliPillButtonStyle())
                    Button(L("Pois")) {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        timer.setHoldTarget(0)
                    }.buttonStyle(CaliPillButtonStyle())
                    Spacer()
                }

                Text(timer.holdTargetSec > 0
                     ? "Hälytys soi automaattisesti kohdassa \(TimerController.fmtSecShort(timer.holdTargetSec)) (kello jatkaa mittaamista)."
                     : "Ei tavoitehälytystä — sekuntikello mittaa vapaasti.")
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
            }
            .caliGlassCard(padding: 13)

            Button(L("+ Kirjaa kierros / pito")) { timer.recordLap() }
                .buttonStyle(CaliPillButtonStyle(primary: true))

            if !timer.holdLaps.isEmpty {
                VStack(spacing: 6) {
                    ForEach(Array(timer.holdLaps.enumerated()), id: \.offset) { idx, val in
                        HStack {
                            Text("Pito #\(timer.holdLaps.count - idx)")
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Text(TimerController.formatClock(val, tenths: true))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(CaliTheme.fgStrong)
                            Button("×") { timer.deleteLap(at: idx) }
                                .buttonStyle(CaliPillButtonStyle())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .caliGlassTile(radius: 12)
                    }
                }
            }
        }
    }

    // MARK: - Interval Controls

    private var intervalControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(lang.t("INTERVALLIAJASTIN (TYÖ / LEPO / KIERROKSET)"))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Työ (mm:ss)")).font(.caption2).foregroundStyle(CaliTheme.fgDim)
                    CaliKeypadTextField(
                        text: $intWorkText,
                        placeholder: "00:40",
                        allowColon: true,
                        alignment: .left,
                        onDone: { applyIntervalFromInputs() }
                    )
                    .frame(height: 36)
                    .padding(.horizontal, 8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Lepo (mm:ss)")).font(.caption2).foregroundStyle(CaliTheme.fgDim)
                    CaliKeypadTextField(
                        text: $intRestText,
                        placeholder: "00:20",
                        allowColon: true,
                        alignment: .left,
                        onDone: { applyIntervalFromInputs() }
                    )
                    .frame(height: 36)
                    .padding(.horizontal, 8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Kierrokset")).font(.caption2).foregroundStyle(CaliTheme.fgDim)
                    CaliKeypadTextField(
                        text: $intRoundsText,
                        placeholder: "6",
                        allowColon: false,
                        alignment: .left,
                        onDone: { applyIntervalFromInputs() }
                    )
                    .frame(height: 36)
                    .padding(.horizontal, 8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                Button(L("Aseta arvot")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    applyIntervalFromInputs()
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(CaliPillButtonStyle(primary: true))

                Button("Tabata 20/10 × 8") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    timer.applyIntervalPreset(work: 20, rest: 10, rounds: 8)
                }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(CaliPillButtonStyle())

                Button("EMOM 45/15 × 6") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    timer.applyIntervalPreset(work: 45, rest: 15, rounds: 6)
                }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(CaliPillButtonStyle())

                Button("30/30 × 5") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    timer.applyIntervalPreset(work: 30, rest: 30, rounds: 5)
                }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(CaliPillButtonStyle())
            }
        }
        .caliGlassCard(padding: 13)
    }

    // MARK: - Audio & Display Panel

    private var audioPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(lang.t("ÄÄNI, VOIMAKKUUS & NÄYTTÖ"))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)

            Menu {
                ForEach(CalmSoundKind.allCases) { kind in
                    Button {
                        timer.sound = kind
                        if kind != .silent {
                            CalmSoundEngine.shared.play(kind, volume: timer.volume)
                        }
                    } label: {
                        if timer.sound == kind {
                            Label(kind.label, systemImage: "checkmark")
                        } else {
                            Text(kind.label)
                        }
                    }
                }
            } label: {
                HStack {
                    Text(timer.sound.label)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(CaliTheme.fgDim)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .caliGlassTile(radius: 10)
            }

            HStack(spacing: 8) {
                Image(systemName: "speaker.fill").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                Slider(
                    value: Binding(
                        get: { Double(timer.volume) },
                        set: { timer.volume = Int($0.rounded()) }
                    ),
                    in: 0...100,
                    step: 1,
                    onEditingChanged: { editing in
                        if !editing && timer.sound != .silent {
                            CalmSoundEngine.shared.play(timer.sound, volume: timer.volume)
                        }
                    }
                )
                .tint(CaliTheme.doneCircle)
                Image(systemName: "speaker.wave.3.fill").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                Text("\(timer.volume) %")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(CaliTheme.fg)
                    .frame(width: 36, alignment: .trailing)
            }

            Toggle(lang.t("3–2–1 loppuhetken laskentaäänet"), isOn: $timer.countdownTicks)
                .font(.caption)
                .tint(CaliTheme.doneCircle)
                .foregroundStyle(CaliTheme.fg)

            Toggle(lang.t("Pidä näyttö päällä ajastimen käydessä"), isOn: $timer.keepScreenAwake)
                .font(.caption)
                .tint(CaliTheme.todayBlue)
                .foregroundStyle(CaliTheme.fg)
        }
        .caliGlassCard(padding: 13)
    }

    // MARK: - Helpers

    private func syncInputsFromController() {
        syncCustomRestInputs()
        syncHoldTargetInputs()
        syncIntervalInputs()
    }

    private func syncCustomRestInputs() {
        let total = Int(timer.restDuration)
        customMinText = "\(total / 60)"
        customSecText = "\(total % 60)"
    }

    private func syncHoldTargetInputs() {
        holdTargetMinText = "\(timer.holdTargetSec / 60)"
        holdTargetSecText = "\(timer.holdTargetSec % 60)"
    }

    private func formatMMSS(_ sec: Int) -> String {
        let s = max(0, sec)
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    private func parseMMSS(_ text: String, fallback: Int) -> Int {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ".", with: ":")
        if cleaned.contains(":") {
            let parts = cleaned.split(separator: ":", omittingEmptySubsequences: false)
            if parts.count == 2, let m = Int(parts[0]), let s = Int(parts[1]) {
                return min(3599, max(5, m * 60 + min(59, max(0, s))))
            }
        }
        if let raw = Int(cleaned) {
            return min(3599, max(5, raw))
        }
        return fallback
    }

    private func syncIntervalInputs() {
        intWorkText = formatMMSS(timer.intWork)
        intRestText = formatMMSS(timer.intRest)
        intRoundsText = "\(timer.intRounds)"
    }

    private func readCustomSeconds() -> Int {
        let m = min(59, max(0, Int(customMinText) ?? 0))
        let s = min(59, max(0, Int(customSecText) ?? 0))
        return min(3599, max(5, m * 60 + s))
    }

    private func applyHoldTargetFromInputs() {
        let m = min(59, max(0, Int(holdTargetMinText) ?? 0))
        let s = min(59, max(0, Int(holdTargetSecText) ?? 0))
        let total = min(3599, m * 60 + s)
        if total != timer.holdTargetSec {
            timer.setHoldTarget(total)
        }
    }

    private func applyIntervalFromInputs() {
        let w = parseMMSS(intWorkText, fallback: timer.intWork)
        let r = parseMMSS(intRestText, fallback: timer.intRest)
        let rnd = min(50, max(1, Int(intRoundsText) ?? timer.intRounds))
        if w != timer.intWork || r != timer.intRest || rnd != timer.intRounds {
            timer.applyIntervalConfig(work: w, rest: r, rounds: rnd)
        }
        syncIntervalInputs()
    }

    private var isActive: Bool {
        switch timer.mode {
        case .rest: return timer.restRunning
        case .hold: return timer.holdRunning
        case .interval: return timer.intRunning
        case .guided: return false
        }
    }

    private var primaryLabel: String {
        if isActive { return lang.t("Tauko") }
        switch timer.mode {
        case .rest:
            return timer.restRemaining < timer.restDuration && timer.restRemaining > 0 ? lang.t("Jatka") : lang.t("Aloita")
        case .hold:
            return timer.holdElapsed > 0 ? lang.t("Jatka") : lang.t("Aloita")
        case .interval:
            let phaseTotal = TimeInterval(timer.intPhase == .work ? timer.intWork : timer.intRest)
            return timer.intRemaining < phaseTotal && timer.intRemaining > 0 ? lang.t("Jatka") : lang.t("Aloita")
        case .guided:
            return lang.t("Aloita")
        }
    }

    private var displayDigits: String {
        switch timer.mode {
        case .rest:
            return TimerController.formatClock(timer.restRemaining, tenths: false)
        case .hold:
            return TimerController.formatClock(timer.currentHoldElapsed(), tenths: true)
        case .interval:
            return TimerController.formatClock(timer.intRemaining, tenths: false)
        case .guided:
            return "00:00"
        }
    }

    private var ringProgress: CGFloat {
        switch timer.mode {
        case .rest:
            guard timer.restDuration > 0 else { return 0 }
            return CGFloat(max(0, min(1, timer.restRemaining / timer.restDuration)))
        case .hold:
            let elap = timer.currentHoldElapsed()
            if timer.holdTargetSec > 0 {
                return CGFloat(min(1.0, elap / Double(timer.holdTargetSec)))
            }
            return CGFloat(elap.truncatingRemainder(dividingBy: 60) / 60.0)
        case .interval:
            let total = Double(timer.intPhase == .work ? timer.intWork : timer.intRest)
            guard total > 0 else { return 0 }
            return CGFloat(max(0, min(1, timer.intRemaining / total)))
        case .guided:
            return 0
        }
    }

    private var ringColor: Color {
        switch timer.mode {
        case .rest:
            return timer.restRunning ? CaliTheme.doneCircle : CaliTheme.todayBlue
        case .hold:
            return timer.holdTargetFired ? CaliTheme.doneCircle : CaliTheme.gold
        case .interval:
            return timer.intPhase == .work ? CaliTheme.doneCircle : CaliTheme.todayBlue
        case .guided:
            return CaliTheme.doneCircle
        }
    }

    private var statusText: String {
        switch timer.mode {
        case .rest:
            if timer.restRunning { return "Sarjatauko käynnissä…" }
            if timer.restRemaining <= 0 { return "Aika täynnä — seuraava sarja! 🔥" }
            return "Sarjatauko · valmis"
        case .hold:
            if timer.holdRunning {
                return timer.holdTargetFired ? "Tavoite saavutettu — pidä vielä! 🔥" : "Pito käynnissä — pidä linja!"
            }
            return timer.holdTargetSec > 0 ? "Pito · tavoite \(TimerController.fmtSecShort(timer.holdTargetSec))" : "Pito / Sekuntikello"
        case .interval:
            if timer.intRunning {
                return "\(lang.t(timer.intPhase.rawValue)) · \(lang.t("kierros")) \(timer.intRound) / \(timer.intRounds)"
            }
            if timer.intRemaining <= 0 && timer.intRound >= timer.intRounds {
                return lang.t("Intervalli valmis! 🔥")
            }
            return "\(lang.t("Intervalli")) · \(lang.t(timer.intPhase.rawValue)) \(timer.intRound)/\(timer.intRounds)"
        case .guided:
            return lang.t("Ohjattu treeni")
        }
    }
}

struct CaliPillButtonStyle: ButtonStyle {
    var primary: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = Capsule(style: .continuous)
        configuration.label
            .font(.caption.weight(.semibold))
            .foregroundStyle(CaliTheme.fgStrong)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background {
                ZStack {
                    shape.fill(primary ? CaliTheme.doneCircle.opacity(0.22) : CaliTheme.card2)
                    shape.fill(CaliTheme.glassSheen)
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CaliTheme.glassRim(accent: primary ? CaliTheme.doneCircle : nil, strong: primary), lineWidth: primary ? 1.1 : 0.85)
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

// MARK: - Custom OLED Numeric Keypad (OK button cleanly under '7', zero overlap!)

struct CaliKeypadTextField: UIViewRepresentable {
    @Binding var text: String
    var placeholder: String = ""
    var allowColon: Bool = false
    var alignment: NSTextAlignment = .left
    var onDone: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.delegate = context.coordinator
        tf.font = UIFont.monospacedDigitSystemFont(ofSize: 15, weight: .medium)
        tf.textColor = UIColor(white: 0.90, alpha: 1.0)
        tf.tintColor = UIColor(red: 0.34, green: 0.80, blue: 0.52, alpha: 1.0)
        tf.textAlignment = alignment
        tf.autocorrectionType = .no
        tf.spellCheckingType = .no
        tf.smartQuotesType = .no
        tf.keyboardAppearance = .dark
        tf.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: UIColor(white: 0.45, alpha: 1.0)]
        )
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.addTarget(context.coordinator, action: #selector(Coordinator.textChanged(_:)), for: .editingChanged)

        let keypad = CaliNumericKeypadView(allowColon: allowColon)
        keypad.onInsert = { [weak tf, weak coord = context.coordinator] str in
            guard let tf else { return }
            tf.insertText(str)
            coord?.syncFromField(tf)
        }
        keypad.onBackspace = { [weak tf, weak coord = context.coordinator] in
            guard let tf else { return }
            tf.deleteBackward()
            coord?.syncFromField(tf)
        }
        keypad.onClear = { [weak tf, weak coord = context.coordinator] in
            guard let tf else { return }
            tf.text = ""
            coord?.syncFromField(tf)
        }
        keypad.onDone = { [weak tf, weak coord = context.coordinator] in
            guard let tf else { return }
            coord?.syncFromField(tf)
            tf.resignFirstResponder()
            coord?.parent.onDone()
        }
        tf.inputView = keypad
        tf.inputAccessoryView = nil
        tf.text = text
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if !uiView.isFirstResponder, uiView.text != text {
            uiView.text = text
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: CaliKeypadTextField
        init(_ parent: CaliKeypadTextField) { self.parent = parent }

        func syncFromField(_ tf: UITextField) {
            let val = tf.text ?? ""
            if parent.text != val {
                parent.text = val
            }
        }

        @objc func textChanged(_ tf: UITextField) {
            syncFromField(tf)
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            syncFromField(textField)
            textField.resignFirstResponder()
            parent.onDone()
            return true
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            syncFromField(textField)
        }
    }
}

private final class CaliNumericKeypadView: UIInputView {
    var onInsert: ((String) -> Void)?
    var onBackspace: (() -> Void)?
    var onClear: (() -> Void)?
    var onDone: (() -> Void)?

    private let allowColon: Bool

    init(allowColon: Bool) {
        self.allowColon = allowColon
        let h: CGFloat = allowColon ? 286 : 244
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: h), inputViewStyle: .keyboard)
        autoresizingMask = [.flexibleWidth]
        allowsSelfSizing = true
        buildLayout()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildLayout() {
        backgroundColor = UIColor(red: 0.05, green: 0.055, blue: 0.07, alpha: 0.96)

        let root = UIStackView()
        root.axis = .vertical
        root.spacing = 7
        root.distribution = .fill
        root.translatesAutoresizingMaskIntoConstraints = false
        addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 8),
            root.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -8),
            root.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            root.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -8)
        ])

        if allowColon {
            let helperRow = UIStackView()
            helperRow.axis = .horizontal
            helperRow.spacing = 7
            helperRow.distribution = .fillEqually
            helperRow.heightAnchor.constraint(equalToConstant: 36).isActive = true

            helperRow.addArrangedSubview(makeKey(title: ":", subtitle: "mm:ss", style: .secondary) { [weak self] in
                self?.onInsert?(":")
            })
            helperRow.addArrangedSubview(makeKey(title: "00", subtitle: nil, style: .secondary) { [weak self] in
                self?.onInsert?("00")
            })
            helperRow.addArrangedSubview(makeKey(title: "Tyhjennä", subtitle: nil, style: .secondary) { [weak self] in
                self?.onClear?()
            })
            root.addArrangedSubview(helperRow)
        }

        let gridRows: [[String]] = [
            ["1", "2", "3"],
            ["4", "5", "6"],
            ["7", "8", "9"]
        ]
        for rowVals in gridRows {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 7
            row.distribution = .fillEqually
            row.heightAnchor.constraint(equalToConstant: 50).isActive = true
            for digit in rowVals {
                row.addArrangedSubview(makeKey(title: digit, subtitle: nil, style: .digit) { [weak self] in
                    self?.onInsert?(digit)
                })
            }
            root.addArrangedSubview(row)
        }

        // Bottom row: [ ✓ OK ] directly under '7', [ 0 ] under '8', [ ⌫ ] under '9'
        let bottomRow = UIStackView()
        bottomRow.axis = .horizontal
        bottomRow.spacing = 7
        bottomRow.distribution = .fillEqually
        bottomRow.heightAnchor.constraint(equalToConstant: 50).isActive = true

        bottomRow.addArrangedSubview(makeKey(title: "✓ OK", subtitle: nil, style: .confirm) { [weak self] in
            self?.onDone?()
        })
        bottomRow.addArrangedSubview(makeKey(title: "0", subtitle: nil, style: .digit) { [weak self] in
            self?.onInsert?("0")
        })
        let backBtn = makeKey(title: "⌫", subtitle: nil, style: .secondary) { [weak self] in
            self?.onBackspace?()
        }
        let lp = UILongPressGestureRecognizer(target: self, action: #selector(handleLongBackspace(_:)))
        backBtn.addGestureRecognizer(lp)
        bottomRow.addArrangedSubview(backBtn)

        root.addArrangedSubview(bottomRow)
    }

    @objc private func handleLongBackspace(_ gr: UILongPressGestureRecognizer) {
        if gr.state == .began {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            onClear?()
        }
    }

    private enum KeyStyle { case digit, secondary, confirm }

    private func makeKey(title: String, subtitle: String?, style: KeyStyle, action: @escaping () -> Void) -> UIButton {
        var cfg = UIButton.Configuration.filled()
        cfg.cornerStyle = .fixed
        cfg.background.cornerRadius = 11
        cfg.title = title
        cfg.subtitle = subtitle

        switch style {
        case .digit:
            cfg.baseBackgroundColor = UIColor(white: 0.16, alpha: 1.0)
            cfg.baseForegroundColor = UIColor(white: 0.94, alpha: 1.0)
            cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { inc in
                var out = inc
                out.font = UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .medium)
                return out
            }
        case .secondary:
            cfg.baseBackgroundColor = UIColor(white: 0.11, alpha: 1.0)
            cfg.baseForegroundColor = UIColor(white: 0.80, alpha: 1.0)
            cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { inc in
                var out = inc
                out.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
                return out
            }
        case .confirm:
            cfg.baseBackgroundColor = UIColor(red: 0.16, green: 0.42, blue: 0.26, alpha: 1.0)
            cfg.baseForegroundColor = UIColor(red: 0.72, green: 0.96, blue: 0.80, alpha: 1.0)
            cfg.background.strokeColor = UIColor(red: 0.34, green: 0.80, blue: 0.52, alpha: 0.55)
            cfg.background.strokeWidth = 1.0
            cfg.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { inc in
                var out = inc
                out.font = UIFont.systemFont(ofSize: 17, weight: .bold)
                return out
            }
        }

        let btn = UIButton(configuration: cfg, primaryAction: UIAction { _ in
            UIImpactFeedbackGenerator(style: style == .confirm ? .medium : .light).impactOccurred()
            action()
        })
        return btn
    }
}
