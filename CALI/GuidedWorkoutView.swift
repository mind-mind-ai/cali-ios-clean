import SwiftUI
import UIKit

@MainActor
final class GuidedWorkoutController: ObservableObject {
    @Published var activeProgram: WorkoutProgram?
    @Published var previewProgramId: String?
    @Published var selectedCategoryFilter: String = "all"
    @Published var targetDateKey: String = CaliDate.iso(Date())

    @Published var currentIndex: Int = 0
    @Published var completedSets: [String: Int] = [:]
    @Published var elapsedSeconds: Int = 0
    @Published var totalRestSeconds: Int = 0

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

    func start(program: WorkoutProgram, dateKey: String? = nil, sound: CalmSoundKind, volume: Int, ticks: Bool) {
        soundKind = sound
        soundVolume = volume
        countdownTicks = ticks
        activeProgram = program
        previewProgramId = program.id
        if let dk = dateKey { targetDateKey = dk }
        currentIndex = 0
        completedSets = [:]
        elapsedSeconds = 0
        totalRestSeconds = 0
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

        // Start rest timer automatically unless all exercises are done
        if totalCompletedSets < totalTargetSets {
            startRest(seconds: TimeInterval(exercise.restSeconds))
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
        let secs = max(10, min(300, seconds))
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
        let rem = max(5, min(300, end.timeIntervalSinceNow + delta))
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
                sessionLog: log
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
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var editingProgram: WorkoutProgram?
    @State private var creatingNewProgram = false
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
        .sheet(item: $editingProgram) { prog in
            WorkoutProgramEditorSheet(existing: prog)
                .environmentObject(store)
        }
        .sheet(isPresented: $creatingNewProgram) {
            WorkoutProgramEditorSheet(existing: nil)
                .environmentObject(store)
        }
        .alert("Palauta oletusohjelmat?", isPresented: $showResetAlert) {
            Button("Palauta", role: .destructive) {
                store.mutate { $0.workoutPrograms = nil }
            }
            Button(lang.t("Peruuta"), role: .cancel) {}
        } message: {
            Text("Kaikki omat muokkaukset korvataan oletusohjelmilla.")
        }
        .alert("Lopeta treeni tallentamatta?", isPresented: $showStopAlert) {
            Button("Lopeta", role: .destructive) { guided.cancelSession() }
            Button(lang.t("Peruuta"), role: .cancel) {}
        } message: {
            Text("Nykyisen treenin eteneminen tyhjennetään.")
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
                    Button("Lopeta") { showStopAlert = true }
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
                        Text("SARJATAUKO")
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
                    Button("Ohita") { guided.stopRest() }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
                .padding(12)
                .caliGlassTile(radius: 14, accent: CaliTheme.todayBlue)
            }

            // Active Exercise Hero Card
            if let cur = guided.currentExercise {
                let doneSets = guided.completedSets[cur.id] ?? 0
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(cur.phase == "warmup" ? "LÄMMITTELY" : "PÄÄTREENI")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(cur.phase == "warmup" ? CaliTheme.gold : CaliTheme.doneCircle)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background((cur.phase == "warmup" ? CaliTheme.gold : CaliTheme.doneCircle).opacity(0.16))
                            .clipShape(Capsule())
                        Spacer()
                        Text("Sarja \(min(doneSets + 1, cur.sets)) / \(cur.sets)")
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgStrong)
                    }

                    Text(cur.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)

                    Text("Tavoite: \(cur.sets) × \(cur.target) · Tauko \(cur.restSeconds) s")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.todayBlue)

                    if !cur.cue.isEmpty {
                        Text(cur.cue)
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fg)
                    }

                    // Built-in Hold Timer for static hold exercises
                    if cur.holdSeconds > 0 {
                        HStack(spacing: 10) {
                            if guided.holdRunning {
                                Text(TimerController.formatClock(guided.holdRemaining, tenths: false))
                                    .font(.title3.weight(.bold).monospacedDigit())
                                    .foregroundStyle(CaliTheme.gold)
                                Spacer()
                                Button("Pysäytä pito") { guided.stopHold() }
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
                                Text("Sarja valmis (tauko \(cur.restSeconds) s)")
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

            // Full exercise checklist
            VStack(alignment: .leading, spacing: 7) {
                Text("LIIKELISTA (NAPAUTA VAIHTAAKSESI)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)

                ForEach(Array(program.exercises.enumerated()), id: \.element.id) { idx, ex in
                    let done = guided.completedSets[ex.id] ?? 0
                    let isCur = idx == guided.currentIndex
                    let isDone = done >= ex.sets
                    HStack(spacing: 8) {
                        Button {
                            guided.currentIndex = idx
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
                    Text("Tallenna treeni kalenteriin ✓")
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
        let list = store.state.activeWorkoutPrograms
        if guided.selectedCategoryFilter == "all" { return list }
        return list.filter { $0.category == guided.selectedCategoryFilter }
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
                Button("+ Uusi") { creatingNewProgram = true }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            // Program cards
            ForEach(filteredPrograms) { prog in
                let isExpanded = guided.previewProgramId == prog.id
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
                            Button("Aloita") {
                                guided.start(
                                    program: prog,
                                    dateKey: guided.targetDateKey,
                                    sound: timer.sound,
                                    volume: timer.volume,
                                    ticks: timer.countdownTicks
                                )
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))

                            Button(lang.t("Muokkaa")) {
                                editingProgram = prog
                            }
                            .buttonStyle(CaliPillButtonStyle())
                        }
                    }

                    if isExpanded {
                        Divider().overlay(CaliTheme.border)

                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(Array(prog.exercises.enumerated()), id: \.element.id) { idx, ex in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(idx + 1).")
                                        .font(.caption2.weight(.bold).monospacedDigit())
                                        .foregroundStyle(ex.phase == "warmup" ? CaliTheme.gold : CaliTheme.fgDim)
                                        .frame(width: 18, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(ex.name)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(CaliTheme.fgStrong)
                                        if !ex.cue.isEmpty {
                                            Text(ex.cue)
                                                .font(.system(size: 10.5))
                                                .foregroundStyle(CaliTheme.fgDim)
                                        }
                                    }
                                    Spacer(minLength: 4)
                                    Text("\(ex.sets) × \(ex.target)")
                                        .font(.caption2.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(CaliTheme.todayBlue)
                                }
                                .padding(.vertical, 2)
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

            if store.state.workoutPrograms != nil {
                HStack {
                    Spacer()
                    Button("Palauta oletusohjelmat") { showResetAlert = true }
                        .buttonStyle(CaliPillButtonStyle())
                }
            }

            // Detailed Past Guided Workouts History
            if !loggedSessions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AIEMMAT OHJATUT TREENIT")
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
                            Picker("Kategoria", selection: $category) {
                                ForEach(WorkoutType.workoutCases) { wt in
                                    Text(wt.label).tag(wt.rawValue)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))

                            Picker("Taso", selection: $level) {
                                ForEach(levels, id: \.self) { lv in
                                    Text(lv).tag(lv)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        TextField("Lyhyt kuvaus", text: $summary)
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
                            Button("+ Lisää liike") {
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
                                    Picker("Vaihe", selection: $ex.phase) {
                                        Text("Lämmittely").tag("warmup")
                                        Text("Päätreeni").tag("main")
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

                                TextField("Liikkeen nimi", text: $ex.name)
                                    .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                                HStack(spacing: 6) {
                                    Stepper("Sarjat: \(ex.sets)", value: $ex.sets, in: 1...12)
                                        .font(.caption)
                                    TextField("Toistot / aika", text: $ex.target)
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
                            Text("Poista ohjelma")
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
                ToolbarItem(placement: .cancellationAction) { Button("Peruuta") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tallenna") { save() }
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
                Button("Poista", role: .destructive) {
                    if let p = existing {
                        store.mutate { s in
                            var list = s.activeWorkoutPrograms
                            list.removeAll { $0.id == p.id }
                            s.workoutPrograms = list.isEmpty ? nil : list
                        }
                    }
                    dismiss()
                }
                Button("Peruuta", role: .cancel) {}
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
