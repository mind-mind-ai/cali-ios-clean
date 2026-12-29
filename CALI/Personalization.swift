import Foundation
import SwiftUI
import UIKit

// MARK: - Cross-Tab Navigation Bridge (Zero-Race Deep Jumps)

@MainActor
final class CaliNavigationBridge: ObservableObject {
    static let shared = CaliNavigationBridge()
    @Published var pendingMediaSubTab: MediaSubTab? = nil
    @Published var pendingAtlasMode: AtlasMode? = nil
    @Published var allowHiddenTimerModeOnce: TimerMode? = nil
    private init() {}
}

// MARK: - Personalization Preferences (Hide / Edit Anything for Personal Use)

struct CustomAtlasExercise: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var groupRaw: String
    var primaryRaws: [String]
    var secondaryRaws: [String]
    var packageRaws: [String]
    var level: String
    var summary: String
    var steps: [String]
    var tip: String
    var poseAsset: String
    var isJumpRope: Bool
    var motionPresetId: String
}

struct PersonalizationPrefs: Codable, Equatable {
    // Hidden bottom tabs (MainTab.rawValue). Calendar cannot be hidden.
    var hiddenTabs: [String] = []
    // Hidden UI sections across views (SectionKey.rawValue)
    var hiddenSections: [String] = []
    // Hidden timer modes (TimerMode.rawValue)
    var hiddenTimerModes: [String] = []
    // Hidden media sub-tabs (MediaSubTab raw key)
    var hiddenMediaSubTabs: [String] = []

    // Hidden item IDs
    var hiddenExerciseIds: [String] = []
    var hiddenSkillIds: [String] = []
    var hiddenProgramIds: [String] = []

    // Edited built-in exercises (keyed by exercise.id) and newly created custom exercises
    var exerciseOverrides: [String: CustomAtlasExercise] = [:]
    var customExercises: [CustomAtlasExercise] = []

    // Quick inline edit/hide buttons visible across cards
    var quickHideControls: Bool = false
}

enum AppSectionKey: String, CaseIterable, Identifiable {
    // Calendar
    case calSummary = "cal.summary"
    case calActiveGoal = "cal.activeGoal"
    case calFocusNotes = "cal.focusNotes"
    case calMonthNote = "cal.monthNote"
    // Stats
    case statsKPI = "stats.kpi"
    case statsJourney = "stats.journey"
    case statsBalance = "stats.balance"
    case statsWeight = "stats.weight"
    case statsMonthly = "stats.monthly"
    case statsHeatmap = "stats.heatmap"
    // Media & Guide
    case mediaProgressPhotos = "media.progressPhotos"
    case mediaGuideMeals = "media.guideMeals"
    case mediaGuideWeekly = "media.guideWeekly"
    case mediaGuidePillars = "media.guidePillars"

    var id: String { rawValue }

    var groupTitle: String {
        switch self {
        case .calSummary, .calActiveGoal, .calFocusNotes, .calMonthNote: return "Kalenteri"
        case .statsKPI, .statsJourney, .statsBalance, .statsWeight, .statsMonthly, .statsHeatmap: return "Tilastot"
        case .mediaProgressPhotos, .mediaGuideMeals, .mediaGuideWeekly, .mediaGuidePillars: return "Kuvat & Ohje"
        }
    }

    var title: String {
        switch self {
        case .calSummary: return "Yhteenveto & pikakortit"
        case .calActiveGoal: return "Aktiivinen taitotavoite"
        case .calFocusNotes: return "Fokushuomiot"
        case .calMonthNote: return "Kuukausimuistiinpano"
        case .statsKPI: return "Suorituskyky KPI-kortit"
        case .statsJourney: return "Matka-kortti"
        case .statsBalance: return "Treenitasapaino"
        case .statsWeight: return "Painokäyrä & loki"
        case .statsMonthly: return "Kuukausitrendi"
        case .statsHeatmap: return "Lämpökartta"
        case .mediaProgressPhotos: return "Omat kehityskuvat"
        case .mediaGuideMeals: return "Ruokasuunnitelma"
        case .mediaGuideWeekly: return "Viikkosuunnitelma"
        case .mediaGuidePillars: return "Treenipilarit"
        }
    }
}

@MainActor
final class PersonalizationManager: ObservableObject {
    static let shared = PersonalizationManager()

    @Published var prefs: PersonalizationPrefs {
        didSet { persist() }
    }

    private let storageKey = "cali_personalization_prefs_v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(PersonalizationPrefs.self, from: data) {
            self.prefs = decoded
        } else {
            self.prefs = PersonalizationPrefs()
        }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(prefs) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    // MARK: - Section Visibility

    func isSectionVisible(_ key: AppSectionKey) -> Bool {
        !prefs.hiddenSections.contains(key.rawValue)
    }

    func setSectionVisible(_ key: AppSectionKey, _ visible: Bool) {
        if visible {
            prefs.hiddenSections.removeAll { $0 == key.rawValue }
        } else if !prefs.hiddenSections.contains(key.rawValue) {
            prefs.hiddenSections.append(key.rawValue)
        }
    }

    // MARK: - Tab Visibility

    func isTabVisible(_ tab: MainTab) -> Bool {
        if tab == .calendar { return true }
        return !prefs.hiddenTabs.contains(tab.rawValue)
    }

    func setTabVisible(_ tab: MainTab, _ visible: Bool) {
        guard tab != .calendar else { return }
        if visible {
            prefs.hiddenTabs.removeAll { $0 == tab.rawValue }
        } else if !prefs.hiddenTabs.contains(tab.rawValue) {
            prefs.hiddenTabs.append(tab.rawValue)
        }
    }

    var visibleTabs: [MainTab] {
        let tabs = MainTab.allCases.filter { isTabVisible($0) }
        return tabs.isEmpty ? [.calendar] : tabs
    }

    // MARK: - Timer Mode Visibility

    func isTimerModeVisible(_ mode: TimerMode) -> Bool {
        !prefs.hiddenTimerModes.contains(mode.rawValue)
    }

    func setTimerModeVisible(_ mode: TimerMode, _ visible: Bool) {
        if visible {
            prefs.hiddenTimerModes.removeAll { $0 == mode.rawValue }
        } else {
            let remaining = TimerMode.allCases.filter { $0 != mode && isTimerModeVisible($0) }
            guard !remaining.isEmpty else { return }
            if !prefs.hiddenTimerModes.contains(mode.rawValue) {
                prefs.hiddenTimerModes.append(mode.rawValue)
            }
        }
    }

    var visibleTimerModes: [TimerMode] {
        let modes = TimerMode.allCases.filter { isTimerModeVisible($0) }
        return modes.isEmpty ? [.rest] : modes
    }

    // MARK: - Media SubTab Visibility

    func isMediaSubTabVisible(_ tab: MediaSubTab) -> Bool {
        !prefs.hiddenMediaSubTabs.contains(tab.rawValue)
    }

    func setMediaSubTabVisible(_ tab: MediaSubTab, _ visible: Bool) {
        if visible {
            prefs.hiddenMediaSubTabs.removeAll { $0 == tab.rawValue }
        } else {
            let remaining = MediaSubTab.allCases.filter { $0 != tab && isMediaSubTabVisible($0) }
            guard !remaining.isEmpty else { return }
            if !prefs.hiddenMediaSubTabs.contains(tab.rawValue) {
                prefs.hiddenMediaSubTabs.append(tab.rawValue)
            }
        }
    }

    var visibleMediaSubTabs: [MediaSubTab] {
        let tabs = MediaSubTab.allCases.filter { isMediaSubTabVisible($0) }
        return tabs.isEmpty ? [.muscles] : tabs
    }

    // MARK: - Exercises (Hide / Edit / Add Custom)

    func isExerciseHidden(_ id: String) -> Bool {
        prefs.hiddenExerciseIds.contains(id)
    }

    func hideExercise(_ id: String) {
        if !prefs.hiddenExerciseIds.contains(id) {
            prefs.hiddenExerciseIds.append(id)
        }
    }

    func unhideExercise(_ id: String) {
        prefs.hiddenExerciseIds.removeAll { $0 == id }
    }

    func isCustomExercise(_ id: String) -> Bool {
        prefs.customExercises.contains { $0.id == id }
    }

    func isOverriddenBuiltIn(_ id: String) -> Bool {
        prefs.exerciseOverrides[id] != nil
    }

    func saveExercise(_ custom: CustomAtlasExercise, isBuiltIn: Bool) {
        if isBuiltIn {
            prefs.exerciseOverrides[custom.id] = custom
        } else if let idx = prefs.customExercises.firstIndex(where: { $0.id == custom.id }) {
            prefs.customExercises[idx] = custom
        } else {
            prefs.customExercises.append(custom)
        }
    }

    func deleteCustomExercise(_ id: String) {
        prefs.customExercises.removeAll { $0.id == id }
        prefs.hiddenExerciseIds.removeAll { $0 == id }
    }

    func resetBuiltInExercise(_ id: String) {
        prefs.exerciseOverrides.removeValue(forKey: id)
    }

    func resolvedExercises(includeHidden: Bool = false) -> [AtlasExercise] {
        let builtIns = AtlasCatalog.exercises.map { ex -> AtlasExercise in
            if let ov = prefs.exerciseOverrides[ex.id] {
                return AtlasExercise.fromCustom(ov, fallback: ex)
            }
            return ex
        }
        let customs = prefs.customExercises.map { AtlasExercise.fromCustom($0, fallback: nil) }
        let all = builtIns + customs
        if includeHidden { return all }
        return all.filter { !prefs.hiddenExerciseIds.contains($0.id) }
    }

    // MARK: - Skills & Programs Hide/Unhide

    func isSkillHidden(_ id: String) -> Bool {
        prefs.hiddenSkillIds.contains(id)
    }

    func hideSkill(_ id: String) {
        if !prefs.hiddenSkillIds.contains(id) {
            prefs.hiddenSkillIds.append(id)
        }
    }

    func unhideSkill(_ id: String) {
        prefs.hiddenSkillIds.removeAll { $0 == id }
    }

    func isProgramHidden(_ id: String) -> Bool {
        prefs.hiddenProgramIds.contains(id)
    }

    func hideProgram(_ id: String) {
        if !prefs.hiddenProgramIds.contains(id) {
            prefs.hiddenProgramIds.append(id)
        }
    }

    func unhideProgram(_ id: String) {
        prefs.hiddenProgramIds.removeAll { $0 == id }
    }

    var totalHiddenCount: Int {
        prefs.hiddenTabs.count
            + prefs.hiddenSections.count
            + prefs.hiddenTimerModes.count
            + prefs.hiddenMediaSubTabs.count
            + prefs.hiddenExerciseIds.count
            + prefs.hiddenSkillIds.count
            + prefs.hiddenProgramIds.count
    }

    func restoreAllHidden() {
        prefs.hiddenTabs = []
        prefs.hiddenSections = []
        prefs.hiddenTimerModes = []
        prefs.hiddenMediaSubTabs = []
        prefs.hiddenExerciseIds = []
        prefs.hiddenSkillIds = []
        prefs.hiddenProgramIds = []
    }

    // MARK: - Quick Presets ("Cali Lite" vs "Täysi CALI")

    var isCaliLiteActive: Bool {
        Set(prefs.hiddenTabs) == Set([MainTab.skills.rawValue, MainTab.stats.rawValue]) &&
        Set(prefs.hiddenTimerModes) == Set([TimerMode.guided.rawValue]) &&
        Set(prefs.hiddenMediaSubTabs) == Set([MediaSubTab.photos.rawValue, MediaSubTab.guide.rawValue])
    }

    var isFullModeActive: Bool {
        prefs.hiddenTabs.isEmpty &&
        prefs.hiddenTimerModes.isEmpty &&
        prefs.hiddenMediaSubTabs.isEmpty &&
        prefs.hiddenSections.isEmpty
    }

    func applyCaliLitePreset() {
        prefs.hiddenTabs = [MainTab.skills.rawValue, MainTab.stats.rawValue]
        prefs.hiddenTimerModes = [TimerMode.guided.rawValue]
        prefs.hiddenMediaSubTabs = [MediaSubTab.photos.rawValue, MediaSubTab.guide.rawValue]
        prefs.hiddenSections = []
    }

    func applyFullPreset() {
        prefs.hiddenTabs = []
        prefs.hiddenTimerModes = []
        prefs.hiddenMediaSubTabs = []
        prefs.hiddenSections = []
    }
}

// MARK: - Central Personalization Sheet ("Muokkaa näkymää")

struct PersonalizationSheet: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var personal = PersonalizationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Quick Mode Preset ("Cali Lite" vs "Täysi CALI")
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("PIKAVALINTA · TILA"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        HStack(spacing: 10) {
                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    personal.applyCaliLitePreset()
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "bolt.fill")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(personal.isCaliLiteActive ? CaliTheme.gold : CaliTheme.fg)
                                        Text("Cali Lite")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(CaliTheme.fgStrong)
                                        Spacer()
                                        if personal.isCaliLiteActive {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.caption)
                                                .foregroundStyle(CaliTheme.gold)
                                        }
                                    }
                                    Text(L("Kalenteri · Ajastin · Lihakset"))
                                        .font(.caption2)
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                }
                                .padding(11)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(personal.isCaliLiteActive ? CaliTheme.gold.opacity(0.14) : CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(personal.isCaliLiteActive ? CaliTheme.gold.opacity(0.65) : CaliTheme.border, lineWidth: personal.isCaliLiteActive ? 1.2 : 0.9)
                                )
                            }
                            .buttonStyle(.plain)

                            Button {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    personal.applyFullPreset()
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "sparkles")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(personal.isFullModeActive ? CaliTheme.doneCircle : CaliTheme.fg)
                                        Text(L("Täysi CALI"))
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(CaliTheme.fgStrong)
                                        Spacer()
                                        if personal.isFullModeActive {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.caption)
                                                .foregroundStyle(CaliTheme.doneCircle)
                                        }
                                    }
                                    Text(L("Kaikki välilehdet & tilat"))
                                        .font(.caption2)
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                }
                                .padding(11)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(personal.isFullModeActive ? CaliTheme.doneCircle.opacity(0.14) : CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(personal.isFullModeActive ? CaliTheme.doneCircle.opacity(0.65) : CaliTheme.border, lineWidth: personal.isFullModeActive ? 1.2 : 0.9)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .caliGlassCard(accent: personal.isCaliLiteActive ? CaliTheme.gold : nil, strong: true)

                    // Quick Edit/Hide Mode Switch
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: $personal.prefs.quickHideControls) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L("Pikamuokkaus & piilotus korteissa"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(CaliTheme.fgStrong)
                                Text(L("Näytä silmä- ja muokkauspainikkeet suoraan korteissa ja liikkeissä."))
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                        }
                        .tint(CaliTheme.gold)
                    }
                    .caliGlassCard(accent: personal.prefs.quickHideControls ? CaliTheme.gold : nil, strong: true)

                    // Bottom Navigation Tabs
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("ALAPALKIN VÄLILEHDET"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        ForEach(MainTab.allCases.filter { $0 != .calendar }, id: \.self) { tab in
                            Toggle(isOn: Binding(
                                get: { personal.isTabVisible(tab) },
                                set: { personal.setTabVisible(tab, $0) }
                            )) {
                                HStack(spacing: 8) {
                                    Image(systemName: tab.icon)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(CaliTheme.gold)
                                        .frame(width: 20)
                                    Text(lang.t(tab.title))
                                        .font(.subheadline)
                                        .foregroundStyle(CaliTheme.fgStrong)
                                }
                            }
                            .tint(CaliTheme.gold)
                        }
                    }
                    .caliGlassCard()

                    // Timer Modes & Media Subtabs
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("AJASTIN-TILAT"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        ForEach(TimerMode.allCases, id: \.self) { mode in
                            Toggle(isOn: Binding(
                                get: { personal.isTimerModeVisible(mode) },
                                set: { personal.setTimerModeVisible(mode, $0) }
                            )) {
                                Text(lang.t(mode.rawValue))
                                    .font(.subheadline)
                                    .foregroundStyle(CaliTheme.fgStrong)
                            }
                            .tint(CaliTheme.gold)
                        }

                        Divider().overlay(CaliTheme.border)

                        Text(L("KUVAT & LIHAKSET -OSIOT"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        ForEach(MediaSubTab.allCases, id: \.self) { sub in
                            Toggle(isOn: Binding(
                                get: { personal.isMediaSubTabVisible(sub) },
                                set: { personal.setMediaSubTabVisible(sub, $0) }
                            )) {
                                Text(
                                    sub == .photos ? "📷 \(lang.t("Kuvat"))" :
                                    (sub == .muscles ? "💪 \(lang.t("Lihakset"))" : "🍽️ \(lang.t("Ohje"))")
                                )
                                    .font(.subheadline)
                                    .foregroundStyle(CaliTheme.fgStrong)
                            }
                            .tint(CaliTheme.gold)
                        }
                    }
                    .caliGlassCard()

                    // Section Toggles grouped by View
                    ForEach(["Kalenteri", "Tilastot", "Kuvat & Ohje"], id: \.self) { group in
                        let keys = AppSectionKey.allCases.filter { $0.groupTitle == group }
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(lang.t(group).uppercased()) · \(lang.t("KORTIT"))")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(CaliTheme.fgDim)

                            ForEach(keys) { key in
                                Toggle(isOn: Binding(
                                    get: { personal.isSectionVisible(key) },
                                    set: { personal.setSectionVisible(key, $0) }
                                )) {
                                    Text(lang.t(key.title))
                                        .font(.subheadline)
                                        .foregroundStyle(CaliTheme.fgStrong)
                                }
                                .tint(CaliTheme.gold)
                            }
                        }
                        .caliGlassCard()
                    }

                    // Hidden Exercises / Skills / Programs Restoration
                    if !personal.prefs.hiddenExerciseIds.isEmpty ||
                       !personal.prefs.hiddenSkillIds.isEmpty ||
                       !personal.prefs.hiddenProgramIds.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(L("PIILOTETUT LIIKKEET, TAIDOT & OHJELMAT"))
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(CaliTheme.fgDim)

                            let allEx = personal.resolvedExercises(includeHidden: true)
                            ForEach(personal.prefs.hiddenExerciseIds, id: \.self) { exId in
                                let label = allEx.first(where: { $0.id == exId })?.name ?? exId
                                hiddenRestoreRow(kind: "Liike", title: label) {
                                    personal.unhideExercise(exId)
                                }
                            }

                            ForEach(personal.prefs.hiddenSkillIds, id: \.self) { skId in
                                let label = store.state.skills.first(where: { $0.id == skId })?.name ?? skId
                                hiddenRestoreRow(kind: "Taito", title: label) {
                                    personal.unhideSkill(skId)
                                }
                            }

                            ForEach(personal.prefs.hiddenProgramIds, id: \.self) { pgId in
                                let label = store.state.activeWorkoutPrograms.first(where: { $0.id == pgId })?.title ?? pgId
                                hiddenRestoreRow(kind: "Ohjelma", title: label) {
                                    personal.unhideProgram(pgId)
                                }
                            }
                        }
                        .caliGlassCard(accent: CaliTheme.todayBlue)
                    }

                    // Reset All Visibility
                    if personal.totalHiddenCount > 0 {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            personal.restoreAllHidden()
                        } label: {
                            HStack {
                                Image(systemName: "eye")
                                Text("\(lang.t("Näytä kaikki piilotetut kohteet")) (\(personal.totalHiddenCount))")
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CaliTheme.gold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CaliTheme.gold.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.gold.opacity(0.45), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .background(CaliTheme.bg)
            .navigationTitle(L("Oma näkymä & piilotus"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(lang.t("Valmis")) { dismiss() }
                        .foregroundStyle(CaliTheme.gold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func hiddenRestoreRow(kind: String, title: String, onRestore: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Text(lang.t(kind))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(CaliTheme.card2)
                .clipShape(Capsule())
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.fgStrong)
                .lineLimit(1)
            Spacer()
            Button(L("Näytä")) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onRestore()
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(CaliTheme.gold)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(CaliTheme.gold.opacity(0.16))
            .clipShape(Capsule())
            .buttonStyle(.plain)
        }
    }
}
