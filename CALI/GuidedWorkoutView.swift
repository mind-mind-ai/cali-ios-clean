import SwiftUI
import UIKit

@MainActor
final class GuidedWorkoutController: ObservableObject {
    @Published var activeProgram: WorkoutProgram?
    @Published var isFreestyleSession: Bool = false
    @Published var freestyleCustomTitle: String? = nil
    @Published var previewProgramId: String?
    @Published var selectedCategoryFilter: String = "all"
    @Published var targetDateKey: String = CaliDate.iso(Date())

    @Published var currentIndex: Int = 0
    @Published var completedSets: [String: Int] = [:]
    @Published var elapsedSeconds: Int = 0
    @Published var totalRestSeconds: Int = 0

    // Customizable rest override (nil = use exercise default)
    @Published var customRestOverrideSec: Int? = nil

    // Rest timer between sets
    @Published var restDuration: TimeInterval = 60
    @Published var restRemaining: TimeInterval = 0
    @Published var restRunning: Bool = false
    private var restEndDate: Date?
    private var restLastTickSec: Int = -1

    // Hold countdown timer (for planks, dead hang, etc.)
    @Published var holdDuration: TimeInterval = 30
    @Published var holdRemaining: TimeInterval = 0
    @Published var holdRunning: Bool = false
    private var holdEndDate: Date?
    private var holdLastTickSec: Int = -1

    @Published var savedBanner: String = ""

    private var sessionStartDate: Date?
    private var startedAtString: String = ""
    private var ticker: Timer?

    // Sound refs supplied from TimerController
    private var soundKind: CalmSoundKind = .chime
    private var soundVolume: Int = 75
    private var countdownTicks: Bool = true

    var isSessionActive: Bool { activeProgram != nil }

    var dockBadgeText: String {
        if holdRunning { return "\(Int(ceil(holdRemaining)))s" }
        if restRunning { return "\(Int(ceil(restRemaining)))s" }
        if isSessionActive { return "\(elapsedSeconds / 60)m" }
        return ""
    }

    var totalCompletedSets: Int {
        completedSets.values.reduce(0, +)
    }

    var totalTargetSets: Int {
        activeProgram?.exercises.reduce(0) { $0 + $1.sets } ?? 0
    }

    var currentExercise: WorkoutExercise? {
        guard let prog = activeProgram, !prog.exercises.isEmpty else { return nil }
        let idx = max(0, min(prog.exercises.count - 1, currentIndex))
        return prog.exercises[idx]
    }

    func prepareForCalendar(type: WorkoutType, state: CaliState, dateKey: String) {
        targetDateKey = dateKey
        savedBanner = ""
        if let match = state.program(matching: type) {
            previewProgramId = match.id
            selectedCategoryFilter = match.category
        } else {
            selectedCategoryFilter = "all"
        }
    }

    func effectiveRestSeconds(for exercise: WorkoutExercise?) -> Int {
        if let custom = customRestOverrideSec {
            return max(5, min(600, custom))
        }
        return exercise?.restSeconds ?? 90
    }

    func adjustCustomRest(delta: Int) {
        let base = effectiveRestSeconds(for: currentExercise)
        let next = max(5, min(600, base + delta))
        customRestOverrideSec = next
        if restRunning {
            adjustRest(delta: TimeInterval(delta))
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func setCustomRest(seconds: Int) {
        let clamped = max(5, min(600, seconds))
        customRestOverrideSec = clamped
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func clearCustomRest() {
        customRestOverrideSec = nil
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func start(
        program: WorkoutProgram,
        dateKey: String? = nil,
        isFreestyle: Bool = false,
        customTitle: String? = nil,
        sound: CalmSoundKind,
        volume: Int,
        ticks: Bool
    ) {
        soundKind = sound
        soundVolume = volume
        countdownTicks = ticks
        activeProgram = program
        isFreestyleSession = isFreestyle
        freestyleCustomTitle = customTitle
        previewProgramId = program.id
        if let dk = dateKey { targetDateKey = dk }
        currentIndex = 0
        completedSets = [:]
        elapsedSeconds = 0
        totalRestSeconds = 0
        customRestOverrideSec = nil
        restRunning = false
        restRemaining = 0
        restEndDate = nil
        holdRunning = false
        holdRemaining = 0
        holdEndDate = nil
        savedBanner = ""
        let now = Date()
        sessionStartDate = now
        let comps = CaliDate.cal.dateComponents([.hour, .minute], from: now)
        startedAtString = String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        ensureTicker()
    }

    func goToPrevious() {
        guard let prog = activeProgram, !prog.exercises.isEmpty else { return }
        currentIndex = max(0, currentIndex - 1)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func goToNext() {
        guard let prog = activeProgram, !prog.exercises.isEmpty else { return }
        currentIndex = min(prog.exercises.count - 1, currentIndex + 1)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func replaceCurrentExercise(with atlasEx: AtlasExercise) {
        guard var prog = activeProgram, !prog.exercises.isEmpty else { return }
        let idx = max(0, min(prog.exercises.count - 1, currentIndex))
        let old = prog.exercises[idx]
        let lang = LanguageManager.activeLanguage
        prog.exercises[idx] = WorkoutExercise(
            id: atlasEx.id,
            name: atlasEx.localizedName(lang),
            muscles: atlasEx.primary.map { LanguageManager.translate($0.rawValue, for: lang) }.joined(separator: ", "),
            phase: old.phase,
            sets: old.sets,
            target: old.target,
            holdSeconds: old.holdSeconds,
            restSeconds: old.restSeconds,
            cue: atlasEx.localizedSummary(lang)
        )
        activeProgram = prog
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func addLiveExercise(name: String, muscles: String, sets: Int, target: String, restSeconds: Int) {
        let cleanName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        guard !cleanName.isEmpty, var prog = activeProgram else { return }
        let ex = WorkoutExercise(
            name: cleanName,
            muscles: String(muscles.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)),
            phase: "main",
            sets: max(1, min(12, sets)),
            target: target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "10" : String(target.prefix(40)),
            restSeconds: max(10, min(600, restSeconds))
        )
        prog.exercises.append(ex)
        activeProgram = prog
        currentIndex = prog.exercises.count - 1
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func syncAudioSettings(sound: CalmSoundKind, volume: Int, ticks: Bool) {
        soundKind = sound
        soundVolume = volume
        countdownTicks = ticks
    }

    func completeSet(for exercise: WorkoutExercise) {
        let prev = completedSets[exercise.id] ?? 0
        let next = min(exercise.sets + 5, prev + 1)
        completedSets[exercise.id] = next
        stopHold()

        UINotificationFeedbackGenerator().notificationOccurred(.success)

        // Advance to next unfinished exercise if current one is complete
        if let prog = activeProgram, next >= exercise.sets {
            if let nextIdx = prog.exercises.indices.first(where: { idx in
                idx > currentIndex && (completedSets[prog.exercises[idx].id] ?? 0) < prog.exercises[idx].sets
            }) ?? prog.exercises.indices.first(where: { idx in
                (completedSets[prog.exercises[idx].id] ?? 0) < prog.exercises[idx].sets
            }) {
                currentIndex = nextIdx
            }
        }

        // Start rest timer automatically using customizable rest override or exercise default
        let restSec = effectiveRestSeconds(for: exercise)
        if totalCompletedSets < totalTargetSets || isFreestyleSession {
            startRest(seconds: TimeInterval(restSec))
        } else {
            stopRest()
            CalmSoundEngine.shared.play(soundKind, volume: soundVolume)
        }
    }

    func adjustSetCount(for exercise: WorkoutExercise, delta: Int) {
        let cur = completedSets[exercise.id] ?? 0
        let next = max(0, min(exercise.sets + 5, cur + delta))
        completedSets[exercise.id] = next
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func startRest(seconds: TimeInterval) {
        let secs = max(5, min(600, seconds))
        restDuration = secs
        restRemaining = secs
        restEndDate = Date().addingTimeInterval(secs)
        restLastTickSec = -1
        restRunning = true
        CalmSoundEngine.shared.setBackgroundKeepAlive(true)
        NotificationManager.shared.scheduleTimerNotification(
            id: "guided-rest",
            title: "CALI · Sarjatauko valmis",
            body: currentExercise.map { "Seuraavaksi: \($0.name) (\($0.target))" } ?? "Seuraava sarja käyntiin!",
            seconds: secs,
            soundKind: soundKind
        )
        ensureTicker()
    }

    func adjustRest(delta: TimeInterval) {
        guard restRunning, let end = restEndDate else { return }
        let rem = max(5, min(600, end.timeIntervalSinceNow + delta))
        restDuration = max(restDuration, rem)
        restRemaining = rem
        restEndDate = Date().addingTimeInterval(rem)
        NotificationManager.shared.scheduleTimerNotification(
            id: "guided-rest",
            title: "CALI · Sarjatauko valmis",
            body: currentExercise.map { "Seuraavaksi: \($0.name) (\($0.target))" } ?? "Seuraava sarja käyntiin!",
            seconds: rem,
            soundKind: soundKind
        )
    }

    func stopRest() {
        restRunning = false
        restRemaining = 0
        restEndDate = nil
        restLastTickSec = -1
        NotificationManager.shared.cancelTimerNotification(id: "guided-rest")
        updateBackgroundKeepAlive()
    }

    func startHold(seconds: Int) {
        let secs = TimeInterval(max(5, min(600, seconds)))
        stopRest()
        holdDuration = secs
        holdRemaining = secs
        holdEndDate = Date().addingTimeInterval(secs)
        holdLastTickSec = -1
        holdRunning = true
        CalmSoundEngine.shared.setBackgroundKeepAlive(true)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        NotificationManager.shared.scheduleTimerNotification(
            id: "guided-hold",
            title: "CALI · Pito valmis!",
            body: currentExercise.map { "\($0.name) (\(seconds) s) suoritettu!" } ?? "Pito valmis!",
            seconds: secs,
            soundKind: soundKind
        )
        ensureTicker()
    }

    func stopHold() {
        holdRunning = false
        holdRemaining = 0
        holdEndDate = nil
        holdLastTickSec = -1
        NotificationManager.shared.cancelTimerNotification(id: "guided-hold")
        updateBackgroundKeepAlive()
    }

    func finishAndLog(into store: CaliStore) {
        guard let prog = activeProgram else { return }
        let items: [LoggedExerciseItem] = prog.exercises.map { ex in
            LoggedExerciseItem(
                id: ex.id,
                name: ex.name,
                completedSets: completedSets[ex.id] ?? 0,
                targetSets: ex.sets,
                target: ex.target
            )
        }
        let log = WorkoutSessionLog(
            programId: prog.id,
            programTitle: prog.title,
            startedAt: startedAtString,
            durationSec: max(1, elapsedSeconds),
            totalSetsDone: totalCompletedSets,
            totalRestSec: totalRestSeconds,
            exercises: items
        )
        let mins = max(1, Int(round(Double(elapsedSeconds) / 60.0)))
        let shortSummary = "\(prog.title) · \(totalCompletedSets)/\(totalTargetSets) sarjaa · \(mins) min"
        let dk = targetDateKey

        store.mutate { s in
            let existing = s.days[dk]
            let combinedNote: String = {
                let prev = (existing?.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if prev.isEmpty || prev.contains(prog.title) {
                    return String(shortSummary.prefix(300))
                }
                return String("\(shortSummary) · \(prev)".prefix(300))
            }()
            s.days[dk] = DayEntry(
                type: prog.category,
                note: combinedNote,
                pr: existing?.pr ?? false,
                emoji: existing?.emoji,
                skillId: existing?.skillId,
                skillResult: existing?.skillResult,
                sessionLog: log,
                customTitle: freestyleCustomTitle ?? existing?.customTitle,
                isFreestyle: isFreestyleSession ? true : existing?.isFreestyle
            )
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        savedBanner = "Tallennettu kalenteriin (\(CaliDate.formatFi(dk))) ✓"
        cancelSession(clearBanner: false)
    }

    func cancelSession(clearBanner: Bool = true) {
        stopRest()
        stopHold()
        activeProgram = nil
        isFreestyleSession = false
        freestyleCustomTitle = nil
        customRestOverrideSec = nil
        sessionStartDate = nil
        ticker?.invalidate()
        ticker = nil
        if clearBanner { savedBanner = "" }
        updateBackgroundKeepAlive()
    }

    func reconcileAfterBackground() {
        tick()
    }

    private func ensureTicker() {
        guard ticker == nil else { return }
        let t = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    private func updateBackgroundKeepAlive() {
        if !restRunning && !holdRunning {
            CalmSoundEngine.shared.setBackgroundKeepAlive(false)
        }
    }

    private func tick() {
        guard activeProgram != nil else {
            ticker?.invalidate()
            ticker = nil
            return
        }
        let now = Date()
        if let start = sessionStartDate {
            elapsedSeconds = max(0, Int(now.timeIntervalSince(start)))
        }

        if restRunning, let end = restEndDate {
            let rem = max(0, end.timeIntervalSince(now))
            let prevSec = Int(ceil(restRemaining))
            restRemaining = rem
            let sec = Int(ceil(rem))
            if sec < prevSec && sec >= 0 {
                totalRestSeconds += (prevSec - sec)
            }
            if countdownTicks && sec <= 3 && sec >= 1 && sec != restLastTickSec {
                restLastTickSec = sec
                CalmSoundEngine.shared.playTick(kind: soundKind, volume: soundVolume)
            }
            if rem <= 0 {
                restRunning = false
                restEndDate = nil
                restLastTickSec = -1
                NotificationManager.shared.cancelTimerNotification(id: "guided-rest")
                CalmSoundEngine.shared.play(soundKind, volume: soundVolume)
                updateBackgroundKeepAlive()
            }
        }

        if holdRunning, let end = holdEndDate {
            let rem = max(0, end.timeIntervalSince(now))
            holdRemaining = rem
            let sec = Int(ceil(rem))
            if countdownTicks && sec <= 3 && sec >= 1 && sec != holdLastTickSec {
                holdLastTickSec = sec
                CalmSoundEngine.shared.playTick(kind: soundKind, volume: soundVolume)
            }
            if rem <= 0 {
                holdRunning = false
                holdEndDate = nil
                holdLastTickSec = -1
                NotificationManager.shared.cancelTimerNotification(id: "guided-hold")
                CalmSoundEngine.shared.play(soundKind, volume: soundVolume)
                updateBackgroundKeepAlive()
            }
        }
    }

    static func formatDuration(_ totalSec: Int) -> String {
        let m = totalSec / 60
        let s = totalSec % 60
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Guided Workout UI Pane

struct GuidedWorkoutPane: View {
    @EnvironmentObject var store: CaliStore
    @EnvironmentObject var guided: GuidedWorkoutController
    @ObservedObject var timer: TimerController
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @State private var showHiddenPrograms = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var editingProgram: WorkoutProgram?
    @State private var inspectingExercise: AtlasExercise?
    @State private var creatingNewProgram = false
    @State private var showFreestyleSheet = false
    @State private var showAddLiveExercise = false
    @State private var liveExName = ""
    @State private var liveExMuscles = ""
    @State private var liveExSets = 3
    @State private var liveExTarget = "10"
    @State private var customRestMinText = "1"
    @State private var customRestSecText = "30"
    @State private var expandedHistoryDateKey: String?
    @State private var showResetAlert = false
    @State private var showStopAlert = false

    private var isRegular: Bool { sizeClass == .regular }

    private let categoryFilters: [(String, String)] = [
        ("all", "Kaikki"),
        ("full", "Full"),
        ("push", "Push"),
        ("pull", "Pull"),
        ("legcore", "Leg/Core"),
        ("upper", "Upper"),
        ("core", "Core"),
        ("skill", "Skill")
    ]

    var body: some View {
        VStack(spacing: 12) {
            if !guided.savedBanner.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(CaliTheme.doneCircle)
                    Text(guided.savedBanner)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Button("×") { guided.savedBanner = "" }
                        .buttonStyle(.plain)
                        .foregroundStyle(CaliTheme.fgDim)
                }
                .padding(10)
                .caliGlassTile(radius: 12, accent: CaliTheme.doneCircle)
            }

            if let active = guided.activeProgram {
                activeSessionView(active)
            } else {
                programLibraryView
            }
        }
        .onAppear {
            guided.syncAudioSettings(sound: timer.sound, volume: timer.volume, ticks: timer.countdownTicks)
        }
        .onChange(of: timer.sound) { _, s in
            guided.syncAudioSettings(sound: s, volume: timer.volume, ticks: timer.countdownTicks)
        }
        .onChange(of: timer.volume) { _, v in
            guided.syncAudioSettings(sound: timer.sound, volume: v, ticks: timer.countdownTicks)
        }
        .sheet(item: $inspectingExercise) { ex in
            ExerciseDetailSheet(exercise: ex)
        }
        .sheet(item: $editingProgram) { prog in
            WorkoutProgramEditorSheet(existing: prog)
                .environmentObject(store)
        }
        .sheet(isPresented: $creatingNewProgram) {
            WorkoutProgramEditorSheet(existing: nil)
                .environmentObject(store)
        }
        .sheet(isPresented: $showFreestyleSheet) {
            FreestyleWorkoutStarterSheet(
                defaultType: WorkoutType(rawValue: guided.selectedCategoryFilter) ?? store.state.nextRecommendedWorkout(),
                onStart: { cat, customTitle in
                    let title = customTitle.isEmpty ? "\(cat.label) — Oma vapaa treeni" : customTitle
                    let prog = WorkoutProgram(
                        id: "freestyle-\(Int(Date().timeIntervalSince1970))",
                        title: title,
                        category: cat.rawValue,
                        level: "Oma",
                        summary: "Vapaa treeni ilman kiinteää kaavaa",
                        exercises: [
                            WorkoutExercise(name: "Oma pääliike #1", muscles: "", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Voit muokata tai lisätä liikkeitä treenin aikana.")
                        ]
                    )
                    guided.start(
                        program: prog,
                        dateKey: guided.targetDateKey,
                        isFreestyle: true,
                        customTitle: customTitle.isEmpty ? nil : customTitle,
                        sound: timer.sound,
                        volume: timer.volume,
                        ticks: timer.countdownTicks
                    )
                }
            )
        }
        .alert("Palauta oletusohjelmat?", isPresented: $showResetAlert) {
            Button(L("Palauta"), role: .destructive) {
                store.mutate { $0.workoutPrograms = nil }
            }
            Button(lang.t("Peruuta"), role: .cancel) {}
        } message: {
            Text("Kaikki omat muokkaukset korvataan oletusohjelmilla.")
        }
        .alert(L("Lopeta treeni tallentamatta?"), isPresented: $showStopAlert) {
            Button(L("Lopeta"), role: .destructive) { guided.cancelSession() }
            Button(lang.t("Peruuta"), role: .cancel) {}
        } message: {
            Text(L("Nykyisen treenin eteneminen tyhjennetään."))
        }
    }

    // MARK: - Active Guided Session View

    private func activeSessionView(_ program: WorkoutProgram) -> some View {
        let pct = guided.totalTargetSets > 0
            ? min(1.0, Double(guided.totalCompletedSets) / Double(guided.totalTargetSets))
            : 0.0

        return VStack(spacing: 12) {
            // Session header & live counters
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(program.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text("Päivä: \(CaliDate.formatFi(guided.targetDateKey))")
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                    Button(L("Lopeta")) { showStopAlert = true }
                        .buttonStyle(CaliPillButtonStyle())
                }

                HStack(spacing: 8) {
                    sessionStatChip(title: "AIKA", value: GuidedWorkoutController.formatDuration(guided.elapsedSeconds), accent: CaliTheme.todayBlue)
                    sessionStatChip(title: "SARJAT", value: "\(guided.totalCompletedSets) / \(guided.totalTargetSets)", accent: CaliTheme.doneCircle)
                    sessionStatChip(title: "TAUKO YHT.", value: GuidedWorkoutController.formatDuration(guided.totalRestSeconds), accent: CaliTheme.gold)
                }

                ProgressView(value: pct)
                    .tint(CaliTheme.doneCircle)
            }
            .caliGlassCard(accent: CaliTheme.doneCircle, strong: true, padding: 13)

            // Active rest banner (if running)
            if guided.restRunning {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("SARJATAUKO"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.todayBlue)
                        Text(TimerController.formatClock(guided.restRemaining, tenths: false))
                            .font(.title2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgStrong)
                    }
                    Spacer()
                    Button("−15 s") { guided.adjustRest(delta: -15) }
                        .buttonStyle(CaliPillButtonStyle())
                    Button("+15 s") { guided.adjustRest(delta: 15) }
                        .buttonStyle(CaliPillButtonStyle())
                    Button(L("Ohita")) { guided.stopRest() }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
                .padding(12)
                .caliGlassTile(radius: 14, accent: CaliTheme.todayBlue)
            }

            // Active Exercise Hero Card
            if let cur = guided.currentExercise {
                let doneSets = guided.completedSets[cur.id] ?? 0
                let effectiveRest = guided.effectiveRestSeconds(for: cur)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(cur.phase == "warmup" ? "LÄMMITTELY" : "PÄÄTREENI")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(cur.phase == "warmup" ? CaliTheme.gold : CaliTheme.doneCircle)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background((cur.phase == "warmup" ? CaliTheme.gold : CaliTheme.doneCircle).opacity(0.16))
                            .clipShape(Capsule())
                        if guided.isFreestyleSession {
                            Text(L("VAPAA TREENI"))
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(CaliTheme.todayBlue)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(CaliTheme.todayBlue.opacity(0.16))
                                .clipShape(Capsule())
                        }
                        Spacer()
                        Text("Sarja \(min(doneSets + 1, cur.sets)) / \(cur.sets)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgStrong)
                    }

                    Text(cur.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .onTapGesture {
                            inspectingExercise = AtlasCatalog.match(workoutExercise: cur)
                        }

                    let matchedAtlas = AtlasCatalog.match(workoutExercise: cur)
                    Exercise3DVideoView(exercise: matchedAtlas)
                        .frame(height: 170)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .onTapGesture {
                            inspectingExercise = matchedAtlas
                        }

                    HStack(spacing: 6) {
                        Button {
                            guided.goToPrevious()
                        } label: {
                            Label(L("Edellinen"), systemImage: "chevron.left")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(CaliPillButtonStyle())
                        .disabled(guided.currentIndex <= 0)

                        Button {
                            inspectingExercise = matchedAtlas
                        } label: {
                            Label(L("Ohjeet"), systemImage: "book.fill")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(CaliPillButtonStyle())

                        Spacer()

                        Button {
                            guided.goToNext()
                        } label: {
                            HStack(spacing: 4) {
                                Text(L("Seuraava"))
                                Image(systemName: "chevron.right")
                            }
                            .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(CaliPillButtonStyle())
                        .disabled(guided.currentIndex >= program.exercises.count - 1)
                    }

                    HStack(spacing: 6) {
                        Button {
                            if let alt = AtlasCatalog.alternative(for: matchedAtlas, harder: false) {
                                guided.replaceCurrentExercise(with: alt)
                            }
                        } label: {
                            Label(L("Helpompi"), systemImage: "arrow.down.circle")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(CaliPillButtonStyle())

                        Button {
                            if let alt = AtlasCatalog.alternative(for: matchedAtlas, harder: true) {
                                guided.replaceCurrentExercise(with: alt)
                            }
                        } label: {
                            Label(L("Vaikeampi"), systemImage: "arrow.up.circle")
                                .font(.caption2.weight(.semibold))
                        }
                        .buttonStyle(CaliPillButtonStyle())

                        Spacer()
                    }

                    if !cur.muscles.isEmpty {
                        Text(cur.muscles)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(CaliTheme.gold)
                    }

                    Text("Tavoite: \(cur.sets) × \(cur.target) · Tauko \(TimerController.fmtSecShort(effectiveRest))" + (guided.customRestOverrideSec != nil ? " (oma)" : ""))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.todayBlue)

                    if !cur.cue.isEmpty {
                        Text(cur.cue)
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fg)
                    }

                    // Customizable Rest Duration Bar (same flexibility as Rest Timer tab!)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(L("MUKAUTETTU SARJATAUKO"))
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            if guided.customRestOverrideSec != nil {
                                Button("Ohjelman oletus (\(TimerController.fmtSecShort(cur.restSeconds)))") {
                                    guided.clearCustomRest()
                                }
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(CaliTheme.gold)
                                .buttonStyle(.plain)
                            }
                        }
                        HStack(spacing: 6) {
                            Button("−15 s") { guided.adjustCustomRest(delta: -15) }
                                .buttonStyle(CaliPillButtonStyle())
                            Button("+15 s") { guided.adjustCustomRest(delta: 15) }
                                .buttonStyle(CaliPillButtonStyle())
                            TextField("1", text: $customRestMinText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                                .font(.caption.monospacedDigit())
                                .frame(width: 36)
                                .padding(.vertical, 5)
                                .background(CaliTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                            Text("m").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                            TextField("30", text: $customRestSecText)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                                .font(.caption.monospacedDigit())
                                .frame(width: 38)
                                .padding(.vertical, 5)
                                .background(CaliTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                            Text("s").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                            Button(L("Aseta")) {
                                let m = max(0, min(10, Int(customRestMinText) ?? 0))
                                let s = max(0, min(59, Int(customRestSecText) ?? 0))
                                let total = max(5, min(600, m * 60 + s))
                                guided.setCustomRest(seconds: total)
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                        }
                    }
                    .padding(9)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    // Built-in Hold Timer for static hold exercises
                    if cur.holdSeconds > 0 {
                        HStack(spacing: 10) {
                            if guided.holdRunning {
                                Text(TimerController.formatClock(guided.holdRemaining, tenths: false))
                                    .font(.title3.weight(.bold).monospacedDigit())
                                    .foregroundStyle(CaliTheme.gold)
                                Spacer()
                                Button(L("Pysäytä pito")) { guided.stopHold() }
                                    .buttonStyle(CaliPillButtonStyle())
                            } else {
                                Button("Aloita \(cur.holdSeconds) s pitoajastin") {
                                    guided.startHold(seconds: cur.holdSeconds)
                                }
                                .buttonStyle(CaliPillButtonStyle())
                                Spacer()
                            }
                        }
                        .padding(9)
                        .background(CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    HStack(spacing: 8) {
                        Button {
                            guided.completeSet(for: cur)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Sarja valmis (tauko \(TimerController.fmtSecShort(effectiveRest)))")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(CaliTheme.doneCircle.opacity(0.24))
                            .clipShape(Capsule(style: .continuous))
                            .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.doneCircle.opacity(0.7), lineWidth: 1.1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .caliGlassCard(accent: CaliTheme.todayBlue, strong: true, padding: 14)
            }

            // Full exercise checklist + mid-workout add exercise
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(L("LIIKELISTA (NAPAUTA VAIHTAAKSESI)"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    Spacer()
                    Button(showAddLiveExercise ? "Sulje" : "+ Lisää liike") {
                        showAddLiveExercise.toggle()
                    }
                    .buttonStyle(CaliPillButtonStyle())
                }

                if showAddLiveExercise {
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Oma liike (esim. Ring Dips, Wall HSPU)", text: $liveExName)
                            .font(.caption)
                            .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                        TextField("Kohdelihakset (valinnainen, esim. Pectoralis · Triceps)", text: $liveExMuscles)
                            .font(.caption)
                            .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                        HStack(spacing: 8) {
                            Stepper("Sarjat: \(liveExSets)", value: $liveExSets, in: 1...12)
                                .font(.caption)
                            TextField(L("Toistot"), text: $liveExTarget)
                                .font(.caption)
                                .frame(width: 72)
                                .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                            Button(L("Lisää")) {
                                guided.addLiveExercise(
                                    name: liveExName,
                                    muscles: liveExMuscles,
                                    sets: liveExSets,
                                    target: liveExTarget,
                                    restSeconds: guided.effectiveRestSeconds(for: guided.currentExercise)
                                )
                                liveExName = ""
                                liveExMuscles = ""
                                showAddLiveExercise = false
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                            .disabled(liveExName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .padding(9)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                ForEach(Array(program.exercises.enumerated()), id: \.element.id) { idx, ex in
                    let done = guided.completedSets[ex.id] ?? 0
                    let isCur = idx == guided.currentIndex
                    let isDone = done >= ex.sets
                    HStack(spacing: 8) {
                        Button {
                            guided.currentIndex = idx
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(isDone ? CaliTheme.doneCircle : (isCur ? CaliTheme.todayBlue : CaliTheme.restCircle))
                                    .frame(width: 8, height: 8)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(idx + 1). \(ex.name)")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isDone ? CaliTheme.fg : CaliTheme.fgStrong)
                                        .lineLimit(1)
                                    Text("\(ex.phase == "warmup" ? "Lämmittely · " : "")\(ex.sets) × \(ex.target)")
                                        .font(.system(size: 10))
                                        .foregroundStyle(CaliTheme.fgDim)
                                }
                                Spacer(minLength: 4)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            inspectingExercise = AtlasCatalog.match(workoutExercise: ex)
                        } label: {
                            Image(systemName: "eye")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(CaliTheme.gold)
                                .frame(width: 26, height: 26)
                                .background(CaliTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                        }
                        .buttonStyle(.plain)

                        Button("−") { guided.adjustSetCount(for: ex, delta: -1) }
                            .font(.caption.weight(.bold))
                            .frame(width: 26, height: 26)
                            .background(CaliTheme.card)
                            .clipShape(Circle())
                            .foregroundStyle(CaliTheme.fg)

                        Text("\(done)/\(ex.sets)")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .foregroundStyle(isDone ? CaliTheme.doneCircle : CaliTheme.fgStrong)
                            .frame(minWidth: 28)

                        Button("+") { guided.adjustSetCount(for: ex, delta: 1) }
                            .font(.caption.weight(.bold))
                            .frame(width: 26, height: 26)
                            .background(CaliTheme.card)
                            .clipShape(Circle())
                            .foregroundStyle(CaliTheme.fgStrong)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .caliGlassTile(radius: 11, accent: isCur ? CaliTheme.todayBlue : nil)
                    .opacity(isDone ? 0.72 : 1)
                }

                Button {
                    guided.finishAndLog(into: store)
                } label: {
                    Text(L("Tallenna treeni kalenteriin ✓"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(CaliTheme.doneCircle.opacity(0.28))
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.doneCircle, lineWidth: 1.2))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .caliGlassCard(padding: 13)
        }
    }

    private func sessionStatChip(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CaliTheme.card2)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: - Program Library & History

    private var filteredPrograms: [WorkoutProgram] {
        let list = store.state.activeWorkoutPrograms.filter { !personal.isProgramHidden($0.id) }
        let base = guided.selectedCategoryFilter == "all"
            ? list
            : list.filter { $0.category == guided.selectedCategoryFilter }
        let recId = store.state.program(matching: store.state.nextRecommendedWorkout())?.id
        return base.sorted { a, b in
            if a.id == recId && b.id != recId { return true }
            if b.id == recId && a.id != recId { return false }
            return false
        }
    }

    private var loggedSessions: [(dateKey: String, entry: DayEntry, log: WorkoutSessionLog)] {
        store.state.days.compactMap { k, v in
            guard let log = v.sessionLog else { return nil }
            return (k, v, log)
        }
        .sorted { $0.dateKey > $1.dateKey }
    }

    private var programLibraryView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Body-part filter row + create custom
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(categoryFilters, id: \.0) { item in
                            let on = guided.selectedCategoryFilter == item.0
                            Button(item.0 == "all" ? lang.t("Kaikki") : item.1) {
                                guided.selectedCategoryFilter = item.0
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(on ? CaliTheme.fgStrong : CaliTheme.fgDim)
                            .padding(.horizontal, 11).padding(.vertical, 6.5)
                            .background(on ? CaliTheme.card2 : CaliTheme.card)
                            .clipShape(Capsule(style: .continuous))
                            .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: on ? CaliTheme.todayBlue : nil, strong: on), lineWidth: 1))
                        }
                    }
                }
                Button(L("Vapaa")) { showFreestyleSheet = true }
                    .buttonStyle(CaliPillButtonStyle())
                Button(L("+ Uusi")) { creatingNewProgram = true }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            // Program cards (today's recommended workout floated to top)
            let recProgId = store.state.program(matching: store.state.nextRecommendedWorkout())?.id
            ForEach(filteredPrograms) { prog in
                let isExpanded = guided.previewProgramId == prog.id
                let isRecommended = prog.id == recProgId
                let catColor = CaliTheme.color(for: prog.workoutType)
                let totalSets = prog.exercises.reduce(0) { $0 + $1.sets }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                guided.previewProgramId = isExpanded ? nil : prog.id
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(prog.workoutType.label)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(catColor)
                                        .padding(.horizontal, 7).padding(.vertical, 2.5)
                                        .background(catColor.opacity(0.16))
                                        .clipShape(Capsule())
                                    if isRecommended {
                                        Text(L("Suositeltu tänään"))
                                            .font(.system(size: 9.5, weight: .bold))
                                            .foregroundStyle(CaliTheme.doneCircle)
                                            .padding(.horizontal, 7).padding(.vertical, 2.5)
                                            .background(CaliTheme.doneCircle.opacity(0.16))
                                            .clipShape(Capsule())
                                    }
                                    Text(prog.level)
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                }
                                Text(prog.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(CaliTheme.fgStrong)
                                    .multilineTextAlignment(.leading)
                                Text("\(prog.exercises.count) liikettä · \(totalSets) sarjaa" + (prog.summary.isEmpty ? "" : " · \(prog.summary)"))
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .trailing, spacing: 6) {
                            Button(L("Aloita")) {
                                guided.start(
                                    program: prog,
                                    dateKey: guided.targetDateKey,
                                    sound: timer.sound,
                                    volume: timer.volume,
                                    ticks: timer.countdownTicks
                                )
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))

                            HStack(spacing: 6) {
                                Button(lang.t("Muokkaa")) {
                                    editingProgram = prog
                                }
                                .buttonStyle(CaliPillButtonStyle())

                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation { personal.hideProgram(prog.id) }
                                } label: {
                                    Image(systemName: "eye.slash")
                                        .font(.caption2.weight(.semibold))
                                }
                                .buttonStyle(CaliPillButtonStyle())
                                .accessibilityLabel("Piilota ohjelma")
                            }
                        }
                    }

                    if isExpanded {
                        Divider().overlay(CaliTheme.border)

                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(Array(prog.exercises.enumerated()), id: \.element.id) { idx, ex in
                                Button {
                                    inspectingExercise = AtlasCatalog.match(workoutExercise: ex)
                                } label: {
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("\(idx + 1).")
                                            .font(.caption2.weight(.bold).monospacedDigit())
                                            .foregroundStyle(ex.phase == "warmup" ? CaliTheme.gold : CaliTheme.fgDim)
                                            .frame(width: 18, alignment: .leading)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(ex.name)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(CaliTheme.fgStrong)
                                                .multilineTextAlignment(.leading)
                                            if !ex.muscles.isEmpty {
                                                Text(ex.muscles)
                                                    .font(.system(size: 10, weight: .medium))
                                                    .foregroundStyle(CaliTheme.gold)
                                            }
                                            if !ex.cue.isEmpty {
                                                Text(ex.cue)
                                                    .font(.system(size: 10.5))
                                                    .foregroundStyle(CaliTheme.fgDim)
                                                    .multilineTextAlignment(.leading)
                                            }
                                        }
                                        Spacer(minLength: 4)
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("\(ex.sets) × \(ex.target)")
                                                .font(.caption2.weight(.semibold).monospacedDigit())
                                                .foregroundStyle(CaliTheme.todayBlue)
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 9, weight: .semibold))
                                                .foregroundStyle(CaliTheme.fgDim)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }

                            if !prog.progressionNote.isEmpty {
                                Text("Progressio: \(prog.progressionNote)")
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.gold)
                                    .padding(.top, 4)
                            }
                        }
                    }
                }
                .caliGlassCard(accent: isExpanded ? catColor : nil, strong: isExpanded, padding: 13)
            }

            if !personal.prefs.hiddenProgramIds.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showHiddenPrograms.toggle() }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "eye.slash")
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fgDim)
                            Text("Piilotetut ohjelmat (\(personal.prefs.hiddenProgramIds.count))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Image(systemName: showHiddenPrograms ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                    .buttonStyle(.plain)

                    if showHiddenPrograms {
                        ForEach(personal.prefs.hiddenProgramIds, id: \.self) { pgId in
                            let label = store.state.activeWorkoutPrograms.first(where: { $0.id == pgId })?.title ?? pgId
                            HStack {
                                Text(label).font(.caption).foregroundStyle(CaliTheme.fg)
                                Spacer()
                                Button(L("Näytä")) {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    personal.unhideProgram(pgId)
                                }
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(CaliTheme.gold)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(CaliTheme.gold.opacity(0.15))
                                .clipShape(Capsule())
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .caliGlassCard(padding: 11)
            }

            if store.state.workoutPrograms != nil {
                HStack {
                    Spacer()
                    Button(L("Palauta oletusohjelmat")) { showResetAlert = true }
                        .buttonStyle(CaliPillButtonStyle())
                }
            }

            // Detailed Past Guided Workouts History
            if !loggedSessions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("AIEMMAT OHJATUT TREENIT"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)

                    ForEach(loggedSessions.prefix(12), id: \.dateKey) { item in
                        let open = expandedHistoryDateKey == item.dateKey
                        let mins = max(1, Int(round(Double(item.log.durationSec) / 60.0)))
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    expandedHistoryDateKey = open ? nil : item.dateKey
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.log.programTitle)
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(CaliTheme.fgStrong)
                                        Text("\(CaliDate.formatFi(item.dateKey)) · \(item.log.totalSetsDone) sarjaa · \(mins) min · tauko \(GuidedWorkoutController.formatDuration(item.log.totalRestSec))")
                                            .font(.caption2)
                                            .foregroundStyle(CaliTheme.fgDim)
                                    }
                                    Spacer()
                                    Image(systemName: open ? "chevron.up" : "chevron.down")
                                        .font(.caption2)
                                        .foregroundStyle(CaliTheme.fgDim)
                                }
                            }
                            .buttonStyle(.plain)

                            if open {
                                Divider().overlay(CaliTheme.border)
                                ForEach(item.log.exercises) { ex in
                                    HStack {
                                        Text(ex.name)
                                            .font(.caption2)
                                            .foregroundStyle(ex.completedSets >= ex.targetSets ? CaliTheme.fgStrong : CaliTheme.fgDim)
                                        Spacer()
                                        Text("\(ex.completedSets)/\(ex.targetSets) × \(ex.target)")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(ex.completedSets >= ex.targetSets ? CaliTheme.doneCircle : CaliTheme.fgDim)
                                    }
                                }
                            }
                        }
                        .padding(10)
                        .caliGlassTile(radius: 12)
                    }
                }
                .caliGlassCard(padding: 13)
            }
        }
    }
}

// MARK: - Editable Workout Program Sheet

struct WorkoutProgramEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss

    let existing: WorkoutProgram?

    @State private var title: String = ""
    @State private var category: String = "full"
    @State private var level: String = "Aloittelija"
    @State private var summary: String = ""
    @State private var progressionNote: String = ""
    @State private var exercises: [WorkoutExercise] = []
    @State private var confirmDelete = false

    private let levels = ["Aloittelija", "Perustaso", "Edistynyt"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("OHJELMAN TIEDOT")
                            .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                        TextField("Ohjelman nimi (esim. Oma Push)", text: $title)
                            .padding(10).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))

                        HStack(spacing: 10) {
                            Picker(L("Kategoria"), selection: $category) {
                                ForEach(WorkoutType.workoutCases) { wt in
                                    Text(wt.label).tag(wt.rawValue)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))

                            Picker(L("Taso"), selection: $level) {
                                ForEach(levels, id: \.self) { lv in
                                    Text(lv).tag(lv)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        TextField(L("Lyhyt kuvaus"), text: $summary)
                            .padding(10).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))

                        TextField("Progressio-ohje (valinnainen)", text: $progressionNote, axis: .vertical)
                            .lineLimit(2...3)
                            .padding(10).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(12).caliGlassTile(radius: 14)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("LIIKKEET (\(exercises.count))")
                                .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Button(L("+ Lisää liike")) {
                                exercises.append(WorkoutExercise(name: "", phase: "main", sets: 3, target: "10", holdSeconds: 0, restSeconds: 60, cue: ""))
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                        }

                        ForEach($exercises) { $ex in
                            let idx = exercises.firstIndex(where: { $0.id == ex.id }) ?? 0
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 6) {
                                    Text("\(idx + 1).")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                    Picker(L("Vaihe"), selection: $ex.phase) {
                                        Text(L("Lämmittely")).tag("warmup")
                                        Text(L("Päätreeni")).tag("main")
                                    }
                                    .pickerStyle(.segmented)
                                    Spacer()
                                    if idx > 0 {
                                        Button("↑") { exercises.swapAt(idx, idx - 1) }
                                            .buttonStyle(CaliPillButtonStyle())
                                    }
                                    if idx < exercises.count - 1 {
                                        Button("↓") { exercises.swapAt(idx, idx + 1) }
                                            .buttonStyle(CaliPillButtonStyle())
                                    }
                                    Button("×") {
                                        exercises.removeAll { $0.id == ex.id }
                                    }
                                    .buttonStyle(CaliPillButtonStyle())
                                }

                                TextField(L("Liikkeen nimi"), text: $ex.name)
                                    .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                                TextField("Kohdelihakset (esim. Pectoralis · Triceps)", text: $ex.muscles)
                                    .font(.caption)
                                    .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                                HStack(spacing: 6) {
                                    Stepper("Sarjat: \(ex.sets)", value: $ex.sets, in: 1...12)
                                        .font(.caption)
                                    TextField(L("Toistot / aika"), text: $ex.target)
                                        .font(.caption)
                                        .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                                        .frame(maxWidth: 110)
                                }

                                HStack(spacing: 8) {
                                    Stepper("Tauko: \(ex.restSeconds) s", value: $ex.restSeconds, in: 15...240, step: 15)
                                        .font(.caption2)
                                }

                                HStack(spacing: 8) {
                                    Stepper("Pito: \(ex.holdSeconds == 0 ? "Ei" : "\(ex.holdSeconds) s")", value: $ex.holdSeconds, in: 0...180, step: 5)
                                        .font(.caption2)
                                }

                                TextField("Tekniikkavinkki (valinnainen)", text: $ex.cue)
                                    .font(.caption)
                                    .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                            }
                            .padding(10)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    if existing != nil {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Text(L("Poista ohjelma"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .navigationTitle(existing == nil ? "Uusi treeniohjelma" : "Muokkaa ohjelmaa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Tallenna")) { save() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let p = existing {
                    title = p.title
                    category = p.category
                    level = p.level
                    summary = p.summary
                    progressionNote = p.progressionNote
                    exercises = p.exercises
                } else {
                    exercises = [
                        WorkoutExercise(name: "Punnerrukset", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "")
                    ]
                }
            }
            .alert("Poista ohjelma?", isPresented: $confirmDelete) {
                Button(L("Poista"), role: .destructive) {
                    if let p = existing {
                        store.mutate { s in
                            var list = s.activeWorkoutPrograms
                            list.removeAll { $0.id == p.id }
                            s.workoutPrograms = list.isEmpty ? nil : list
                        }
                    }
                    dismiss()
                }
                Button(L("Peruuta"), role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let cleanTitle = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        guard !cleanTitle.isEmpty else { return }
        let cleanExercises = exercises.compactMap { ex -> WorkoutExercise? in
            let name = String(ex.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
            guard !name.isEmpty else { return nil }
            return WorkoutExercise(
                id: ex.id,
                name: name,
                muscles: String(ex.muscles.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)),
                phase: ex.phase,
                sets: ex.sets,
                target: String(ex.target.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40)),
                holdSeconds: ex.holdSeconds,
                restSeconds: ex.restSeconds,
                cue: String(ex.cue.trimmingCharacters(in: .whitespacesAndNewlines).prefix(220))
            )
        }
        let updated = WorkoutProgram(
            id: existing?.id ?? "prog-\(Int(Date().timeIntervalSince1970))",
            title: cleanTitle,
            category: category,
            level: level,
            summary: String(summary.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180)),
            progressionNote: String(progressionNote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(320)),
            exercises: cleanExercises
        )
        store.mutate { s in
            var list = s.activeWorkoutPrograms
            if let idx = list.firstIndex(where: { $0.id == updated.id }) {
                list[idx] = updated
            } else {
                list.insert(updated, at: 0)
            }
            s.workoutPrograms = list
        }
        dismiss()
    }
}

// MARK: - Freestyle / Unlisted Workout Starter Sheet

struct FreestyleWorkoutStarterSheet: View {
    @Environment(\.dismiss) private var dismiss
    let defaultType: WorkoutType
    let onStart: (WorkoutType, String) -> Void

    @State private var selectedType: WorkoutType = .push
    @State private var customTitle: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("TREENIKATEGORIA (KALENTERIMERKINTÄ)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CaliTheme.fgDim)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 4), spacing: 7) {
                    ForEach(WorkoutType.workoutCases) { wt in
                        let on = selectedType == wt
                        Button(wt.label) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            selectedType = wt
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(on ? CaliTheme.fgStrong : CaliTheme.fg)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(on ? CaliTheme.color(for: wt).opacity(0.22) : CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(on ? CaliTheme.color(for: wt) : CaliTheme.border, lineWidth: 1))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("OMA NIMI (VALINNAINEN — ESIM. RENKAAT, ULKOSALI, OMA PUSH)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    TextField("Tyhjä = \(selectedType.label) (Oma vapaa treeni)", text: $customTitle)
                        .padding(10)
                        .background(CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }

                Text("Vapaa treeni käynnistää kokonaiskellon ja mukautettavan sarjataukoajastimen ilman kiinteää ohjelmakaavaa. Voit lisätä liikkeitä treenin aikana.")
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)

                Button {
                    let clean = String(customTitle.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        onStart(selectedType, clean)
                    }
                } label: {
                    Text(L("Aloita vapaa treeni"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(CaliTheme.doneCircle.opacity(0.26))
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).stroke(CaliTheme.doneCircle, lineWidth: 1.2))
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(16)
            .background(CaliTheme.bg)
            .navigationTitle(L("Vapaa / Oma treeni"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
            }
            .onAppear { selectedType = defaultType.isDone ? defaultType : .push }
        }
        .preferredColorScheme(.dark)
    }
}
