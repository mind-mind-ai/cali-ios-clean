import SwiftUI
import UIKit

struct CalendarView: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var notif = NotificationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    var onOpenSkills: () -> Void
    var onStartGuidedWorkout: (WorkoutType, String) -> Void
    @Binding var externalEditDateKey: String?

    private var isRegular: Bool { sizeClass == .regular }

    @State private var viewYear: Int = CaliDate.cal.component(.year, from: Date())
    @State private var viewMonth: Int = CaliDate.cal.component(.month, from: Date())
    @State private var editingDateKey: String?
    @State private var showMonthPicker: Bool = false
    @State private var newFocusText: String = ""
    @State private var newFocusCat: String = "all"
    @State private var editingFocusNote: FocusNote?
    @State private var monthNoteDraft: String = ""
    @State private var monthNoteSavedFlash: Bool = false
    @State private var showAllGoalSteps: Bool = false

    private let focusCategories: [(String, String)] = [
        ("all", "Kaikki"), ("push", "Push"), ("pull", "Pull"), ("leg", "Leg"), ("legcore", "Leg/Core"), ("skill", "Skill")
    ]

    private var ymKey: String {
        String(format: "%04d-%02d", viewYear, viewMonth)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: isRegular ? 16 : 12) {
                if notif.authStatus == .notDetermined {
                    notificationPromptBanner
                }
                if personal.isSectionVisible(.calSummary) {
                    summaryStrip
                }
                calendarHeroCard
                if personal.isSectionVisible(.calActiveGoal) {
                    activeGoalPanel
                }
                if personal.isSectionVisible(.calFocusNotes) {
                    focusNotesSection
                }
                if personal.isSectionVisible(.calMonthNote) {
                    monthNoteCard
                }
            }
            .caliAdaptiveContainer(isRegular: isRegular)
        }
        .background(CaliTheme.bg)
        .onAppear {
            syncMonthNoteDraft()
            consumeExternalEditKey()
        }
        .onChange(of: ymKey) { _, _ in syncMonthNoteDraft() }
        .onChange(of: store.state.monthNotes) { _, _ in syncMonthNoteDraft() }
        .onChange(of: externalEditDateKey) { _, _ in consumeExternalEditKey() }
        .sheet(item: Binding(
            get: { editingDateKey.map { IdentifiableString(id: $0) } },
            set: { editingDateKey = $0?.id }
        )) { item in
            DayEditorSheet(
                dateKey: item.id,
                onStartGuided: { wt in
                    editingDateKey = nil
                    onStartGuidedWorkout(wt, item.id)
                }
            )
            .environmentObject(store)
        }
        .sheet(isPresented: $showMonthPicker) {
            MonthQuickJumpSheet(
                selectedYear: $viewYear,
                selectedMonth: $viewMonth
            )
            .environmentObject(store)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingFocusNote) { note in
            FocusNoteEditorSheet(note: note)
                .environmentObject(store)
                .presentationDetents([.medium])
        }
    }

    private func consumeExternalEditKey() {
        if let key = externalEditDateKey {
            if let dt = CaliDate.parse(key) {
                viewYear = CaliDate.cal.component(.year, from: dt)
                viewMonth = CaliDate.cal.component(.month, from: dt)
            }
            editingDateKey = key
            externalEditDateKey = nil
        }
    }

    private func syncMonthNoteDraft() {
        monthNoteDraft = store.state.monthNotes[ymKey] ?? ""
    }

    private var notificationPromptBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "bell.badge.fill")
                .font(.title3)
                .foregroundStyle(CaliTheme.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(lang.t("Treenimuistutukset & ajastimen hälytykset"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CaliTheme.fgStrong)
                Text(lang.t("Saat muistutuksia (esim. \"Älä anna periksi! 💪\") ja ajastimen soiton taustalla."))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
            }
            Spacer(minLength: 4)
            Button(lang.t("Salli")) {
                Task {
                    let ok = await notif.requestAuthorization()
                    if ok { await notif.rescheduleAll(for: store.state) }
                }
            }
            .buttonStyle(CaliPillButtonStyle(primary: true))
        }
        .caliGlassCard(radius: 16, accent: CaliTheme.gold, strong: true, padding: 12)
    }

    private var summaryStrip: some View {
        let next = store.state.nextRecommendedWorkout()
        let todayKey = CaliDate.iso(Date())
        let todayEntry = store.state.days[todayKey]
        let wkCount = thisWeekDoneCount()
        let goal = max(1, store.state.settings.weeklyGoal)
        let mStats = viewedMonthStats()
        let cols = isRegular
            ? Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
            : Array(repeating: GridItem(.flexible(), spacing: 8), count: 2)

        return LazyVGrid(columns: cols, spacing: isRegular ? 10 : 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(lang.t("SEURAAVA TREENI")).font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                HStack(spacing: 6) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onStartGuidedWorkout(next, todayKey)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 8.5, weight: .bold))
                            Text(lang.workoutLabel(next))
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(CaliTheme.color(for: next))
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(CaliTheme.color(for: next).opacity(0.18))
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.color(for: next).opacity(0.42), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 2)
                    Button(todayEntry == nil ? lang.t("Kirjaa") : lang.t("Muokkaa")) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        editingDateKey = todayKey
                    }
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .buttonStyle(CaliPillButtonStyle(primary: todayEntry == nil))
                }
            }
            .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .caliGlassTile(radius: 16, accent: todayEntry == nil ? CaliTheme.color(for: next) : nil)

            VStack(alignment: .leading, spacing: 5) {
                Text(lang.t("VIIKKO & KUUKAUSI")).font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                HStack(spacing: 4) {
                    Text("\(wkCount)/\(goal) \(lang.t("vko"))" + (wkCount >= goal ? " 🔥" : ""))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer(minLength: 2)
                    Text("\(mStats.done) \(lang.t("kk"))")
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(CaliTheme.doneCircle)
                }
                ProgressView(value: min(1.0, Double(wkCount) / Double(goal)))
                    .tint(CaliTheme.doneCircle)
                Text("Push \(mStats.push) · Pull \(mStats.pull) · Leg \(mStats.leg)")
                    .font(.system(size: 10))
                    .foregroundStyle(CaliTheme.fgDim)
                    .lineLimit(1)
            }
            .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .caliGlassTile(radius: 16, accent: wkCount >= goal ? CaliTheme.doneCircle : nil)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                NotificationCenter.default.post(name: Notification.Name("caliOpenMusclesTab"), object: nil)
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(lang.t("LIHAKSET")).font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                        Text(lang.t("Valitse & treenaa"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(lang.t("Lihasryhmät · Hyppynaru · Ulko / Koti"))
                            .font(.system(size: 9.5))
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    Image("pose-atlas")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 50)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .caliGlassTile(radius: 16, accent: CaliTheme.todayBlue)
            }
            .buttonStyle(.plain)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onStartGuidedWorkout(next, todayKey)
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(lang.t("OHJATTU TREENI")).font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                        Text(lang.t("Aloita treeni"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text("\(lang.workoutLabel(next)) · \(lang.t("sarjat & tauot"))")
                            .font(.system(size: 9.5))
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    Image("pose-workout")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 50)
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .caliGlassTile(radius: 16, accent: CaliTheme.gold)
            }
            .buttonStyle(.plain)
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                NotificationCenter.default.post(name: Notification.Name("caliOpenJumpRopeTab"), object: nil)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "figure.jumprope")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(CaliTheme.doneCircle)
                        .frame(width: 30, height: 30)
                        .background(CaliTheme.doneCircle.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.t("Hyppynaru"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .lineLimit(1)
                        Text(lang.t("Ajastin & tekniikat"))
                            .font(.system(size: 9.5))
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .caliGlassTile(radius: 14, accent: CaliTheme.doneCircle)
            }
            .buttonStyle(.plain)

            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                NotificationCenter.default.post(name: Notification.Name("caliOpenProgramsTab"), object: nil)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle.portrait")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(CaliTheme.gold)
                        .frame(width: 30, height: 30)
                        .background(CaliTheme.gold.opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.t("Ohjelmat"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .lineLimit(1)
                        Text(lang.t("Ulko · Koti · Sali"))
                            .font(.system(size: 9.5))
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .caliGlassTile(radius: 14, accent: CaliTheme.gold)
            }
            .buttonStyle(.plain)
        }
    }

    private var calendarHeroCard: some View {
        let dates = CaliDate.monthGridDates(year: viewYear, month: viewMonth)
        let todayKey = CaliDate.iso(Date())
        let gridSpacing: CGFloat = isRegular ? 8 : 5
        let cols = Array(repeating: GridItem(.flexible(), spacing: gridSpacing), count: 7)

        return VStack(alignment: .leading, spacing: isRegular ? 12 : 10) {
            HStack(spacing: 8) {
                // Quick-jump Month & Year dropdown trigger with chevron arrow
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showMonthPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Text("\(lang.monthName(viewMonth)) \(String(viewYear))")
                            .font(isRegular ? .title2.weight(.bold) : .headline.weight(.bold))
                            .foregroundStyle(Color(red: 0.86, green: 0.89, blue: 0.94))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: isRegular ? 16 : 14, weight: .semibold))
                            .foregroundStyle(CaliTheme.todayBlue)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(CaliTheme.card2)
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.todayBlue), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(lang.t("Valitse kuukausi"))

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    Button { stepMonth(-1) } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(CaliPillButtonStyle())
                    Button(lang.t("Tänään")) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.easeInOut(duration: 0.18)) {
                            viewYear = CaliDate.cal.component(.year, from: Date())
                            viewMonth = CaliDate.cal.component(.month, from: Date())
                        }
                    }
                    .buttonStyle(CaliPillButtonStyle())
                    Button { stepMonth(1) } label: { Image(systemName: "chevron.right") }
                        .buttonStyle(CaliPillButtonStyle())
                }
            }

            HStack(spacing: 12) {
                legendDot(CaliTheme.doneCircle, lang.t("Tehty"))
                legendDot(CaliTheme.missCircle, lang.t("Ei tehty"))
                legendDot(CaliTheme.restCircle, "\(lang.t("Lepo")) / \(lang.t("Kipeä"))")
                HStack(spacing: 3) {
                    Text("★").foregroundStyle(CaliTheme.gold)
                    Text("PR").foregroundStyle(CaliTheme.fgDim)
                }.font(.system(size: 10.5))
            }

            LazyVGrid(columns: cols, spacing: gridSpacing) {
                ForEach(Array(lang.current.weekdaysShort.enumerated()), id: \.offset) { _, wd in
                    Text(wd)
                        .font(.system(size: isRegular ? 11 : 10, weight: .bold))
                        .foregroundStyle(CaliTheme.fg)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isRegular ? 6 : 4)
                        .background(CaliTheme.card2.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }

            LazyVGrid(columns: cols, spacing: gridSpacing) {
                ForEach(dates, id: \.self) { date in
                    let key = CaliDate.iso(date)
                    let entry = store.state.days[key]
                    let inMonth = CaliDate.cal.component(.month, from: date) == viewMonth
                    let isToday = key == todayKey
                    dayCell(date: date, key: key, entry: entry, inMonth: inMonth, isToday: isToday)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 36, coordinateSpace: .local)
                    .onEnded { val in
                        guard abs(val.translation.width) > abs(val.translation.height) * 1.4 else { return }
                        if val.translation.width < -45 {
                            stepMonth(1)
                        } else if val.translation.width > 45 {
                            stepMonth(-1)
                        }
                    }
            )
        }
        .caliGlassCard(radius: 22, strong: true, padding: isRegular ? 18 : 13)
    }

    private func dayFootText(for entry: DayEntry?) -> String {
        guard let entry else { return "" }
        if let res = entry.skillResult, !res.isEmpty {
            if let sid = entry.skillId, let sk = store.state.skills.first(where: { $0.id == sid }) {
                let firstWord = sk.name.split(separator: " ").first.map(String.init) ?? sk.name
                return "\(firstWord) \(res)"
            }
            return res
        }
        if !entry.note.isEmpty { return entry.note }
        if entry.isFreestyle == true { return "Oma treeni" }
        return ""
    }

    private func dayCell(date: Date, key: String, entry: DayEntry?, inMonth: Bool, isToday: Bool) -> some View {
        let dayNum = CaliDate.cal.component(.day, from: date)
        let wt = entry?.workoutType
        let foot = dayFootText(for: entry)
        let borderColor: Color = {
            if isToday { return CaliTheme.todayBlue }
            if entry?.pr == true { return CaliTheme.gold }
            if wt?.isDone == true { return CaliTheme.doneCircle.opacity(0.42) }
            return CaliTheme.border
        }()

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            editingDateKey = key
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 2) {
                    Text("\(dayNum)")
                        .font(.system(size: 11, weight: isToday ? .bold : .medium).monospacedDigit())
                        .foregroundStyle(isToday ? CaliTheme.fgStrong : CaliTheme.fgDim)
                    Spacer(minLength: 1)
                    if entry?.pr == true {
                        Text("★").font(.system(size: 9)).foregroundStyle(CaliTheme.gold)
                    }
                    if let em = entry?.emoji, !em.isEmpty, em != "✅" {
                        Text(em).font(.system(size: 9))
                    }
                    if let wt {
                        Circle()
                            .fill(wt.isDone ? CaliTheme.doneCircle : ((wt == .rest || wt == .sick) ? CaliTheme.restCircle : CaliTheme.missCircle))
                            .frame(width: 7.5, height: 7.5)
                    }
                }

                if let wt {
                    let pillText: String = {
                        if let custom = entry?.customTitle, !custom.isEmpty {
                            return custom
                        } else if entry?.isFreestyle == true {
                            return "\(lang.workoutCellLabel(wt))*"
                        } else {
                            return lang.workoutCellLabel(wt)
                        }
                    }()
                    Text(pillText)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(CaliTheme.color(for: wt))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(CaliTheme.color(for: wt).opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }

                Spacer(minLength: 0)

                if !foot.isEmpty {
                    Text(foot)
                        .font(.system(size: 8.5))
                        .foregroundStyle(CaliTheme.fgDim)
                        .lineLimit(1)
                }
            }
            .padding(isRegular ? 7 : 5)
            .frame(maxWidth: .infinity, minHeight: isRegular ? 80 : 62, alignment: .topLeading)
            .background(isToday ? Color(red: 0.045, green: 0.072, blue: 0.115) : CaliTheme.card2.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: isRegular ? 13 : 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: isRegular ? 13 : 10, style: .continuous).strokeBorder(borderColor, lineWidth: isToday || entry?.pr == true ? 1.25 : 0.8))
            .opacity(inMonth ? 1 : 0.28)
        }
        .buttonStyle(.plain)
        .contextMenu {
            let rec = store.state.nextRecommendedWorkout()
            let targetType = (entry?.workoutType.isDone == true ? entry?.workoutType : nil) ?? rec
            Button {
                onStartGuidedWorkout(targetType, key)
            } label: {
                Label(L("Avaa päivän treeni ajastimessa"), systemImage: "play.circle")
            }
            Button {
                quickLog(key: key, type: rec)
            } label: {
                Label("\(L("Pikakirjaa")) \(rec.label)", systemImage: "bolt.fill")
            }
            Button {
                quickLog(key: key, type: .rest)
            } label: {
                Label(L("Merkitse Lepo"), systemImage: "moon.zzz")
            }
            Button {
                editingDateKey = key
            } label: {
                Label("Muokkaa päivää…", systemImage: "pencil")
            }
            if entry != nil {
                Button(role: .destructive) {
                    store.mutate { $0.days.removeValue(forKey: key) }
                } label: {
                    Label(L("Poista merkintä"), systemImage: "trash")
                }
            }
        }
    }

    private func quickLog(key: String, type: WorkoutType) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        store.mutate { s in
            let existing = s.days[key]
            s.days[key] = DayEntry(
                type: type.rawValue,
                note: existing?.note ?? "",
                pr: existing?.pr ?? false,
                emoji: existing?.emoji,
                skillId: existing?.skillId,
                skillResult: existing?.skillResult,
                sessionLog: existing?.sessionLog
            )
        }
    }

    @ViewBuilder
    private var activeGoalPanel: some View {
        if let sk = store.state.activeSkill {
            let doneCount = sk.steps.filter(\.done).count
            let total = max(1, sk.steps.count)
            let pct = sk.steps.isEmpty ? 0 : Int(round(Double(doneCount) / Double(total) * 100))
            let curIdx = sk.steps.firstIndex(where: { !$0.done })

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Text("🎯 \(lang.t("Aktiivinen tavoite"))").font(.caption2.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                    Menu {
                        ForEach(store.state.skills) { item in
                            Button(item.name) {
                                store.mutate { $0.settings.activeSkillId = item.id }
                            }
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text(sk.name).lineLimit(1)
                            Image(systemName: "chevron.down").font(.system(size: 8.5))
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.gold)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(CaliTheme.border, lineWidth: 1))
                    }
                    Spacer(minLength: 4)
                    Text("\(doneCount)/\(sk.steps.count) · \(pct)%")
                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(CaliTheme.fgDim)
                    Button(lang.t("Taidot →"), action: onOpenSkills)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(CaliTheme.card2)
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).stroke(CaliTheme.border, lineWidth: 0.9))
                }

                ProgressView(value: Double(doneCount), total: Double(total))
                    .tint(CaliTheme.gold)
                    .scaleEffect(x: 1, y: 0.75, anchor: .center)

                if let idx = curIdx, idx < sk.steps.count {
                    let st = sk.steps[idx]
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(idx + 1). \(lang.t(st.title))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgStrong)
                                .lineLimit(1)
                            Text(st.target + (st.best.isEmpty ? "" : " · \(st.best)"))
                                .font(.system(size: 10))
                                .foregroundStyle(CaliTheme.fgDim)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Button(lang.t("✓ Tehty")) {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            store.mutate { s in
                                if let si = s.skills.firstIndex(where: { $0.id == sk.id }),
                                   idx < s.skills[si].steps.count {
                                    s.skills[si].steps[idx].done = true
                                    s.skills[si].steps[idx].doneAt = CaliDate.iso(Date())
                                }
                            }
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(CaliTheme.doneCircle.opacity(0.22))
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).stroke(CaliTheme.doneCircle.opacity(0.65), lineWidth: 1))
                    }
                    .padding(.horizontal, 9).padding(.vertical, 7)
                    .caliGlassTile(radius: 10, accent: CaliTheme.todayBlue)
                } else {
                    Text(lang.t("Kaikki portaat suoritettu 🏆"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.doneCircle)
                }

                if sk.steps.count > 1 {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showAllGoalSteps.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(showAllGoalSteps ? lang.t("Piilota portaat") : "\(lang.t("Näytä kaikki portaat")) (\(sk.steps.count))")
                            Image(systemName: showAllGoalSteps ? "chevron.up" : "chevron.down")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(CaliTheme.fgDim)
                    }
                    .buttonStyle(.plain)

                    if showAllGoalSteps {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 6)], spacing: 6) {
                            ForEach(Array(sk.steps.enumerated()), id: \.offset) { idx, st in
                                let isCur = idx == curIdx
                                HStack(spacing: 6) {
                                    if st.done {
                                        Circle().fill(CaliTheme.doneCircle).frame(width: 7, height: 7)
                                    } else if isCur {
                                        Text("🎯").font(.system(size: 10))
                                    } else {
                                        Circle().fill(CaliTheme.restCircle).frame(width: 7, height: 7)
                                    }
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text("\(idx + 1). \(lang.t(st.title))")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(CaliTheme.fgStrong)
                                            .lineLimit(1)
                                        Text(st.target + (st.best.isEmpty ? "" : " · \(st.best)"))
                                            .font(.system(size: 9.5))
                                            .foregroundStyle(CaliTheme.fgDim)
                                            .lineLimit(1)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 8).padding(.vertical, 6)
                                .caliGlassTile(radius: 9, accent: isCur ? CaliTheme.todayBlue : nil)
                                .opacity(st.done ? 0.7 : 1)
                            }
                        }
                    }
                }
            }
            .caliGlassCard(radius: 16, strong: false, padding: 10)
        }
    }

    private var monthNoteCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(lang.monthName(viewMonth)) \(String(viewYear)) · \(lang.t("Muistiinpano & saavutukset"))")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                if monthNoteSavedFlash {
                    Text(lang.t("Tallennettu ✓")).font(.caption2.weight(.semibold)).foregroundStyle(CaliTheme.doneCircle)
                }
            }
            HStack {
                TextField(lang.t("Lisää kuukauden yhteenveto, fiilis tai virstanpylväs…"), text: $monthNoteDraft)
                    .font(.subheadline)
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .onSubmit { saveMonthNote() }
                Button(lang.t("Tallenna")) { saveMonthNote() }
                    .buttonStyle(CaliPillButtonStyle())
            }
        }
        .caliGlassCard(radius: 18, padding: 13)
    }

    private func saveMonthNote() {
        let trimmed = String(monthNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(600))
        store.mutate { s in
            if trimmed.isEmpty { s.monthNotes.removeValue(forKey: ymKey) }
            else { s.monthNotes[ymKey] = trimmed }
        }
        monthNoteSavedFlash = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            monthNoteSavedFlash = false
        }
    }

    private var focusNotesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(lang.t("AKTIIVISET FOKUSMUISTILAPUT"))
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
                .padding(.top, 4)

            if store.state.focusNotes.isEmpty {
                Text(lang.t("Ei aktiivisia muistilappuja."))
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)
            } else {
                ForEach(store.state.focusNotes) { note in
                    let catCol = CaliTheme.color(forCategory: note.category)
                    HStack(spacing: 8) {
                        Text(note.category == "all" ? lang.t("Kaikki") : CaliTheme.categoryLabel(note.category))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(catCol)
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(catCol.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Text(note.text)
                            .font(.subheadline)
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button(lang.t("Muokkaa")) {
                            editingFocusNote = note
                        }
                        .buttonStyle(CaliPillButtonStyle())
                        Button("×") {
                            store.mutate { s in s.focusNotes.removeAll { $0.id == note.id } }
                        }
                        .buttonStyle(CaliPillButtonStyle())
                    }
                    .padding(11)
                    .caliGlassTile(radius: 14)
                }
            }

            HStack(spacing: 6) {
                Menu {
                    ForEach(focusCategories, id: \.0) { item in
                        Button(lang.t(item.1)) { newFocusCat = item.0 }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(lang.categoryLabel(newFocusCat))
                        Image(systemName: "chevron.down").font(.system(size: 9))
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(.horizontal, 8).padding(.vertical, 8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(CaliTheme.border, lineWidth: 1))
                }

                TextField(lang.t("Lisää muistutus (esim. sivuolkapäät…)"), text: $newFocusText)
                    .font(.subheadline)
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .onSubmit { addFocusNote() }

                Button(L("Lisää")) { addFocusNote() }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
            }
        }
    }

    private func addFocusNote() {
        let t = String(newFocusText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        guard !t.isEmpty else { return }
        store.mutate { s in
            s.focusNotes.append(FocusNote(id: "fn-\(Int(Date().timeIntervalSince1970))", category: newFocusCat, text: t))
        }
        newFocusText = ""
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.system(size: 10.5)).foregroundStyle(CaliTheme.fgDim)
        }
    }

    private func stepMonth(_ delta: Int) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeInOut(duration: 0.16)) {
            viewMonth += delta
            if viewMonth < 1 { viewMonth = 12; viewYear -= 1 }
            if viewMonth > 12 { viewMonth = 1; viewYear += 1 }
        }
    }

    private func thisWeekDoneCount() -> Int {
        let mon = CaliDate.startOfWeekMonday(Date())
        return (0..<7).reduce(0) { acc, i in
            guard let d = CaliDate.cal.date(byAdding: .day, value: i, to: mon),
                  let e = store.state.days[CaliDate.iso(d)],
                  e.workoutType.isDone else { return acc }
            return acc + 1
        }
    }

    private func viewedMonthStats() -> (done: Int, miss: Int, push: Int, pull: Int, leg: Int) {
        let prefix = ymKey + "-"
        var d = 0, m = 0, pu = 0, pl = 0, lg = 0
        for (k, v) in store.state.days where k.hasPrefix(prefix) {
            let wt = v.workoutType
            if wt.isDone { d += 1 } else if wt.isMiss { m += 1 }
            if wt == .push { pu += 1 }
            if wt == .pull { pl += 1 }
            if wt == .leg || wt == .legcore { lg += 1 }
        }
        return (d, m, pu, pl, lg)
    }

    private func journeyLabel() -> String {
        guard let start = CaliDate.parse(store.state.settings.startDate) else { return "—" }
        let days = max(0, Int(Date().timeIntervalSince(start) / 86400))
        let y = days / 365
        let m = (days % 365) / 30
        return y > 0 ? "\(y) v \(m) kk" : "\(days) pv"
    }
}

struct IdentifiableString: Identifiable {
    let id: String
}

// MARK: - Month & Year Quick Jump Sheet

struct MonthQuickJumpSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedYear: Int
    @Binding var selectedMonth: Int

    @State private var pickerYear: Int = CaliDate.cal.component(.year, from: Date())

    private var availableYears: [Int] {
        let nowY = CaliDate.cal.component(.year, from: Date())
        var yrs = Set<Int>([nowY - 1, nowY, nowY + 1, selectedYear, pickerYear])
        for k in store.state.days.keys {
            if let y = Int(k.prefix(4)) { yrs.insert(y) }
        }
        if let start = CaliDate.parse(store.state.settings.startDate) {
            yrs.insert(CaliDate.cal.component(.year, from: start))
        }
        return yrs.sorted()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Year selector bar
                    HStack(spacing: 10) {
                        Button {
                            pickerYear -= 1
                        } label: {
                            Image(systemName: "chevron.left")
                                .frame(width: 34, height: 34)
                                .background(CaliTheme.card2)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(availableYears, id: \.self) { yr in
                                    Button(String(yr)) {
                                        pickerYear = yr
                                    }
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(pickerYear == yr ? CaliTheme.fgStrong : CaliTheme.fgDim)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(pickerYear == yr ? CaliTheme.todayBlue.opacity(0.22) : CaliTheme.card2)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(pickerYear == yr ? CaliTheme.todayBlue : CaliTheme.border, lineWidth: 1))
                                }
                            }
                        }

                        Button {
                            pickerYear += 1
                        } label: {
                            Image(systemName: "chevron.right")
                                .frame(width: 34, height: 34)
                                .background(CaliTheme.card2)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }

                    // 3x4 Month Grid with workout counts
                    let nowY = CaliDate.cal.component(.year, from: Date())
                    let nowM = CaliDate.cal.component(.month, from: Date())
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(1..<13, id: \.self) { m in
                            let doneCount = monthDoneCount(year: pickerYear, month: m)
                            let isSelected = pickerYear == selectedYear && m == selectedMonth
                            let isCurrent = pickerYear == nowY && m == nowM

                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                selectedYear = pickerYear
                                selectedMonth = m
                                dismiss()
                            } label: {
                                VStack(spacing: 4) {
                                    Text(CaliDate.monthsFi[m - 1])
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(isSelected ? CaliTheme.fgStrong : (isCurrent ? CaliTheme.todayBlue : CaliTheme.fg))
                                        .lineLimit(1)
                                    HStack(spacing: 4) {
                                        if doneCount > 0 {
                                            Circle().fill(CaliTheme.doneCircle).frame(width: 6, height: 6)
                                            Text("\(doneCount) treeniä")
                                                .font(.system(size: 10).monospacedDigit())
                                                .foregroundStyle(CaliTheme.fgDim)
                                        } else {
                                            Text("—")
                                                .font(.system(size: 10))
                                                .foregroundStyle(CaliTheme.fgDim.opacity(0.6))
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isSelected ? CaliTheme.doneCircle.opacity(0.18) : CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? CaliTheme.doneCircle : (isCurrent ? CaliTheme.todayBlue.opacity(0.6) : CaliTheme.border), lineWidth: isSelected ? 1.3 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Quick jumps
                    HStack(spacing: 8) {
                        Button(L("Tämä kuukausi")) {
                            let d = Date()
                            selectedYear = CaliDate.cal.component(.year, from: d)
                            selectedMonth = CaliDate.cal.component(.month, from: d)
                            dismiss()
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: true))

                        if let start = CaliDate.parse(store.state.settings.startDate) {
                            Button("Aloitus (\(CaliDate.monthsShort[CaliDate.cal.component(.month, from: start) - 1]) \(String(CaliDate.cal.component(.year, from: start)).suffix(2)))") {
                                selectedYear = CaliDate.cal.component(.year, from: start)
                                selectedMonth = CaliDate.cal.component(.month, from: start)
                                dismiss()
                            }
                            .buttonStyle(CaliPillButtonStyle())
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .navigationTitle(L("Siirry kuukauteen"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Sulje")) { dismiss() }
                }
            }
            .onAppear { pickerYear = selectedYear }
        }
        .preferredColorScheme(.dark)
    }

    private func monthDoneCount(year: Int, month: Int) -> Int {
        let pref = String(format: "%04d-%02d-", year, month)
        return store.state.days.filter { $0.key.hasPrefix(pref) && $0.value.workoutType.isDone }.count
    }
}

// MARK: - Focus Note Editor Sheet

struct FocusNoteEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    let note: FocusNote

    @State private var category: String = "all"
    @State private var text: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Kategoria")) {
                    Picker(L("Kategoria"), selection: $category) {
                        Text(L("Kaikki")).tag("all")
                        Text("Push").tag("push")
                        Text("Pull").tag("pull")
                        Text("Leg").tag("leg")
                        Text("Leg/Core").tag("legcore")
                        Text("Skill").tag("skill")
                    }
                }
                Section(L("Teksti")) {
                    TextEditor(text: $text)
                        .frame(minHeight: 90)
                }
                Section {
                    Button("Poista muistilappu", role: .destructive) {
                        store.mutate { s in s.focusNotes.removeAll { $0.id == note.id } }
                        dismiss()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle("Muokkaa muistilappua")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Tallenna")) {
                        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
                        guard !clean.isEmpty else { return }
                        store.mutate { s in
                            if let idx = s.focusNotes.firstIndex(where: { $0.id == note.id }) {
                                s.focusNotes[idx].category = category
                                s.focusNotes[idx].text = clean
                            }
                        }
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                category = note.category
                text = note.text
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Day Editor Sheet

struct DayEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss
    let dateKey: String
    var onStartGuided: ((WorkoutType) -> Void)? = nil

    @AppStorage("cali.lastWorkoutStyle") private var lastWorkoutStyle: Int = 1
    @State private var selectedType: WorkoutType = .push
    @State private var workoutStyle: Int = 1 // 0 = Ohjelman mukaan, 1 = Oma / Vapaa, 2 = Muu (oma nimi)
    @State private var customTitle: String = ""
    @State private var selectedEmoji: String = ""
    @State private var isPr: Bool = false
    @State private var note: String = ""
    @State private var selectedSkillId: String = ""
    @State private var skillResult: String = ""
    @State private var markSkillDone: Bool = false
    @State private var selectedBonusMoves: [String] = []
    @State private var showCustomBonusInput: Bool = false
    @State private var customBonusText: String = ""

    private let bonusPresets = [
        "Muscle-Up", "Handstand", "HSPU", "L-Sit", "Front Lever",
        "Back Lever", "Planche", "Dragon Flag", "Pistol Squat",
        "Human Flag", "Skin the Cat", "Ring Dip", "Archer Pull-Up"
    ]

    private let emojis = [
        "", "🔥", "💪", "⭐", "🏅", "🎂", "🦾",
        "🤸🏻", "✨", "👍🏻", "🧠", "🦺", "🛡️", "🤒",
        "💤", "⚡", "🏆", "🎯", "🚀", "👑", "💯"
    ]

    private var currentSkillStepLabel: String {
        guard !selectedSkillId.isEmpty,
              let sk = store.state.skills.first(where: { $0.id == selectedSkillId }) else {
            return "Tulos"
        }
        if let step = sk.steps.first(where: { !$0.done }) ?? sk.steps.last {
            return "Nykyinen porras: \(step.title)" + (step.target.isEmpty ? "" : " (\(step.target))")
        }
        return "Tulos"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(lang.t("TREENI TAI TILA"))
                        .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 3), spacing: 7) {
                        ForEach(WorkoutType.allCases) { t in
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                selectedType = t
                            } label: {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(t.isDone ? CaliTheme.doneCircle : ((t == .rest || t == .sick) ? CaliTheme.restCircle : CaliTheme.missCircle))
                                        .frame(width: 8, height: 8)
                                    Text(lang.workoutLabel(t)).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(selectedType == t ? CaliTheme.fgStrong : CaliTheme.fg)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(selectedType == t ? CaliTheme.card2 : CaliTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(selectedType == t ? CaliTheme.fgStrong : CaliTheme.border, lineWidth: 1))
                            }
                        }

                        // "+" custom workout / status button
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            selectedType = .full
                            workoutStyle = 2
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.caption.weight(.bold))
                                Text(lang.t("Muu"))
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(workoutStyle == 2 && selectedType.isDone ? CaliTheme.gold : CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(workoutStyle == 2 && selectedType.isDone ? CaliTheme.gold.opacity(0.14) : CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(workoutStyle == 2 && selectedType.isDone ? CaliTheme.gold : CaliTheme.border, lineWidth: 1))
                        }
                    }

                    if selectedType.isDone {
                        let mz = MuscleZone.zones(for: selectedType)
                        if !mz.primary.isEmpty {
                            HStack(spacing: 12) {
                                HStack(spacing: 6) {
                                    CaliBodySilhouetteView(isBack: false, primaryZones: mz.primary, secondaryZones: mz.secondary, onTapZone: nil)
                                        .frame(width: 58, height: 112)
                                    CaliBodySilhouetteView(isBack: true, primaryZones: mz.primary, secondaryZones: mz.secondary, onTapZone: nil)
                                        .frame(width: 58, height: 112)
                                }
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(lang.t("AKTIIVISET LIHAKSET"))
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                    Text(mz.primary.map { lang.t($0.rawValue) }.sorted().joined(separator: " · "))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(CaliTheme.gold)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if !mz.secondary.isEmpty {
                                        Text(mz.secondary.map { lang.t($0.rawValue) }.sorted().joined(separator: " · "))
                                            .font(.caption2)
                                            .foregroundStyle(CaliTheme.todayBlue)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .caliGlassTile(radius: 12, accent: CaliTheme.gold)
                        }

                        VStack(alignment: .leading, spacing: 7) {
                            Text(lang.t("TREENIN TOTEUTUS"))
                                .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                            Picker(L("Toteutus"), selection: $workoutStyle) {
                                Text(L("Ohjelman mukaan")).tag(0)
                                Text(L("Oma / Vapaa")).tag(1)
                                Text(L("Muu treeni")).tag(2)
                            }
                            .pickerStyle(.segmented)

                            if workoutStyle == 1 {
                                Text("\(lang.workoutLabel(selectedType)) — \(lang.t("Kirjaa omana vapaana treeninä (ei sidottu valmisohjelmaan)."))")
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                            } else if workoutStyle == 2 {
                                TextField(lang.t("Oma treenin nimi (esim. Renkaat, Ulkosali, Lenkki)"), text: $customTitle)
                                    .font(.subheadline)
                                    .padding(9)
                                    .background(CaliTheme.card2)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(CaliTheme.todayBlue.opacity(0.6), lineWidth: 1))
                            }
                        }
                    }

                    if let onStartGuided {
                        Button {
                            let wt = selectedType.isDone ? selectedType : store.state.nextRecommendedWorkout()
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                onStartGuided(wt)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "play.circle.fill")
                                Text("\(lang.t("Avaa päivän treeni ajastimessa")) (\(lang.workoutLabel(selectedType.isDone ? selectedType : store.state.nextRecommendedWorkout())))")
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(CaliTheme.todayBlue.opacity(0.20))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(CaliTheme.todayBlue.opacity(0.55), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    if let log = store.state.days[dateKey]?.sessionLog {
                        let mins = max(1, Int(round(Double(log.durationSec) / 60.0)))
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(lang.t("TALLENNETTU TREENILOKI"))
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(CaliTheme.doneCircle)
                                Spacer()
                                Text("\(log.startedAt) · \(mins) min · tauko \(GuidedWorkoutController.formatDuration(log.totalRestSec))")
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                            Text("\(log.programTitle) (\(log.totalSetsDone) sarjaa)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(CaliTheme.fgStrong)
                            ForEach(log.exercises) { ex in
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
                        .padding(11)
                        .caliGlassTile(radius: 12, accent: CaliTheme.doneCircle)
                    }

                    Text(lang.t("MOTIVAATIO-EMOJI & TARRAT"))
                        .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(emojis, id: \.self) { em in
                            Button(em.isEmpty ? "—" : em) {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                selectedEmoji = em
                            }
                            .font(.title3)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(selectedEmoji == em ? CaliTheme.gold.opacity(0.20) : CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selectedEmoji == em ? CaliTheme.gold : CaliTheme.border, lineWidth: 1))
                        }
                    }

                    Toggle(lang.t("Huipputreeni / PR ★"), isOn: $isPr)
                        .tint(CaliTheme.gold)
                        .foregroundStyle(CaliTheme.fgStrong)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(lang.t("TAITOHARJOITUS (VALINNAINEN)"))
                            .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                        Picker(L("Taito"), selection: $selectedSkillId) {
                            Text(lang.t("— Ei erillistä taitoa —")).tag("")
                            ForEach(store.state.skills) { sk in
                                Text(sk.name).tag(sk.id)
                            }
                            Text(lang.t("Muu")).tag("__other__")
                        }
                        .pickerStyle(.menu)
                        if selectedSkillId == "__other__" {
                            TextField(lang.t("Mitä erityisharjoitusta teit? (esim. Planche, Human Flag…)"), text: $skillResult)
                                .padding(9).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                        } else if !selectedSkillId.isEmpty {
                            Text(currentSkillStepLabel)
                                .font(.caption)
                                .foregroundStyle(CaliTheme.gold)
                            TextField(lang.t("Tulos (esim. 3×6 tai 35 s)"), text: $skillResult)
                                .padding(9).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                            Toggle(lang.t("Merkitse nykyinen porras suoritetuksi ✓"), isOn: $markSkillDone)
                                .tint(CaliTheme.doneCircle)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("ERIKOISLIIKKEET (VALINNAINEN)"))
                            .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 6)], spacing: 6) {
                            ForEach(bonusPresets, id: \.self) { move in
                                let isOn = selectedBonusMoves.contains(move)
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    if isOn {
                                        selectedBonusMoves.removeAll { $0 == move }
                                    } else {
                                        selectedBonusMoves.append(move)
                                    }
                                } label: {
                                    Text(move)
                                        .font(.caption2.weight(isOn ? .bold : .medium))
                                        .foregroundStyle(isOn ? .black : CaliTheme.fg)
                                        .lineLimit(1)
                                        .frame(maxWidth: .infinity)
                                        .padding(.horizontal, 8).padding(.vertical, 7)
                                        .background(isOn ? CaliTheme.gold : CaliTheme.card2)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().strokeBorder(isOn ? CaliTheme.gold : CaliTheme.border, lineWidth: 0.8))
                                }
                                .buttonStyle(.plain)
                            }
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                showCustomBonusInput.toggle()
                            } label: {
                                Text("+ Muu")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(CaliTheme.todayBlue)
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 8).padding(.vertical, 7)
                                    .background(CaliTheme.todayBlue.opacity(0.14))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().strokeBorder(CaliTheme.todayBlue.opacity(0.55), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }

                        if showCustomBonusInput {
                            HStack(spacing: 6) {
                                TextField("Lisää oma erikoisliike…", text: $customBonusText)
                                    .font(.caption)
                                    .padding(8)
                                    .background(CaliTheme.card2)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                Button(L("Lisää")) {
                                    let t = customBonusText.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty && !selectedBonusMoves.contains(t) {
                                        selectedBonusMoves.append(t)
                                    }
                                    customBonusText = ""
                                }
                                .buttonStyle(CaliPillButtonStyle(primary: true))
                            }
                        }

                        let customOnly = selectedBonusMoves.filter { !bonusPresets.contains($0) }
                        if !customOnly.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(customOnly, id: \.self) { m in
                                    Button {
                                        selectedBonusMoves.removeAll { $0 == m }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(m)
                                            Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                                        }
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 9).padding(.vertical, 5)
                                        .background(CaliTheme.gold)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(lang.t("MUISTIINPANO"))
                            .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                        TextField(lang.t("Fiilis, ennätykset, puolikkaat…"), text: $note, axis: .vertical)
                            .lineLimit(2...4)
                            .padding(9).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    if store.state.days[dateKey] != nil {
                        Button(role: .destructive) {
                            store.mutate { $0.days.removeValue(forKey: dateKey) }
                            dismiss()
                        } label: {
                            Text(lang.t("Poista päivän merkintä"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .navigationTitle(CaliDate.formatFi(dateKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lang.t("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("Tallenna")) { save() }.fontWeight(.semibold)
                }
            }
            .onAppear { loadExisting() }
        }
        .preferredColorScheme(.dark)
    }

    private func loadExisting() {
        if let e = store.state.days[dateKey] {
            selectedType = e.workoutType
            customTitle = e.customTitle ?? ""
            if let ct = e.customTitle, !ct.isEmpty {
                workoutStyle = 2
            } else if e.isFreestyle == true {
                workoutStyle = 1
            } else {
                workoutStyle = 0
            }
            selectedEmoji = e.emoji ?? ""
            isPr = e.pr
            note = e.note
            selectedSkillId = e.skillId ?? ""
            skillResult = e.skillResult ?? ""
            selectedBonusMoves = e.bonusMoves ?? []
        } else {
            selectedType = store.state.nextRecommendedWorkout()
            workoutStyle = lastWorkoutStyle
            customTitle = ""
            selectedBonusMoves = []
        }
    }

    private func save() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if selectedType.isDone {
            lastWorkoutStyle = workoutStyle
        }
        let trimmedNote = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
        let trimmedRes = String(skillResult.trimmingCharacters(in: .whitespacesAndNewlines).prefix(64))
        let trimmedCustom = String(customTitle.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        let finalCustomTitle: String? = (selectedType.isDone && workoutStyle == 2 && !trimmedCustom.isEmpty) ? trimmedCustom : nil
        let finalFreestyle: Bool? = selectedType.isDone ? (workoutStyle == 0 ? false : true) : nil
        let finalBonus: [String]? = selectedBonusMoves.isEmpty ? nil : selectedBonusMoves
        let entry = DayEntry(
            type: selectedType.rawValue,
            note: trimmedNote,
            pr: isPr,
            emoji: selectedEmoji.isEmpty ? nil : selectedEmoji,
            skillId: selectedSkillId.isEmpty ? nil : selectedSkillId,
            skillResult: trimmedRes.isEmpty ? nil : trimmedRes,
            sessionLog: store.state.days[dateKey]?.sessionLog,
            customTitle: finalCustomTitle,
            isFreestyle: finalFreestyle,
            bonusMoves: finalBonus
        )
        store.mutate { s in
            s.days[dateKey] = entry
            if !selectedSkillId.isEmpty,
               let si = s.skills.firstIndex(where: { $0.id == selectedSkillId }),
               let stepIdx = s.skills[si].steps.firstIndex(where: { !$0.done }) {
                if !trimmedRes.isEmpty { s.skills[si].steps[stepIdx].best = String(trimmedRes.prefix(48)) }
                if markSkillDone {
                    s.skills[si].steps[stepIdx].done = true
                    s.skills[si].steps[stepIdx].doneAt = dateKey
                }
            }
        }
        dismiss()
    }
}
