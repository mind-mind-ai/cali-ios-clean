import SwiftUI
import UniformTypeIdentifiers

enum StatsSubTab: String, CaseIterable {
    case overview = "Tilastot"
    case body = "Kehon mitat"
    case settings = "Asetukset"
}

struct StatsView: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var notif = NotificationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showPersonalizationSheet = false

    private var isRegular: Bool { sizeClass == .regular }
    @State private var subTab: StatsSubTab = .overview

    @State private var newWeightDate = Date()
    @State private var newWeightText = ""
    @State private var newWeightNote = ""
    @State private var editingWeightIndex: Int?
    @State private var showAddWeightSheet = false

    @State private var inspectedDay = "Napauta ruutua nähdäksesi tai muokataksesi päivän tietoja."
    @State private var editingHeatmapDateKey: String?

    @State private var startDateDraft: Date = Date()
    @State private var startNoteDraft: String = ""
    @State private var rotAddType: WorkoutType = .push
    @State private var settingsSavedFlash = false

    @State private var showExporter = false
    @State private var exportDoc: CaliBackupDocument?
    @State private var showImporter = false
    @State private var backupMessage = ""
    @State private var confirmReset = false

    var body: some View {
        let summary = computeStats()
        ScrollView {
            VStack(spacing: 12) {
                Picker(L("Osio"), selection: $subTab) {
                    ForEach(StatsSubTab.allCases, id: \.self) { tab in
                        Text(lang.t(tab.rawValue)).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: isRegular ? 440 : .infinity)

                if subTab == .overview {
                    // Pro Hero KPI Banner
                    if personal.isSectionVisible(.statsKPI) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(lang.t("SUORITUSKYKY & ANALYTIIKKA"))
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                    Text(lang.t("Calisthenics-kokonaiskatsaus"))
                                        .font(.headline)
                                        .foregroundStyle(CaliTheme.fgStrong)
                                }
                                Spacer()
                                Image("pose-fire")
                                    .resizable().scaledToFit()
                                    .frame(width: 78, height: 78)
                            }

                            let kpiCols = isRegular
                                ? Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
                                : [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
                            LazyVGrid(columns: kpiCols, spacing: isRegular ? 10 : 8) {
                                kpiBox(lang.t("Treenit yhteensä"), "\(summary.totalDone)", "Keskim. \(String(format: "%.1f", summary.avgPerWeek)) / vko", CaliTheme.doneCircle)
                                kpiBox(lang.t("Aktiivisuus (30 pv)"), "\(summary.pct30) %", "\(summary.done30)/30 · 90: \(summary.pct90) %", CaliTheme.fgStrong)
                                kpiBox(lang.t("Paras viikkoputki"), "\(summary.bestStreak)", "≥ \(store.state.settings.weeklyGoal)/vko · \(summary.curStreak)", CaliTheme.gold)
                                kpiBox(lang.t("Huippupäivät ★"), "\(summary.totalPr)", summary.weightDelta, CaliTheme.fgStrong)
                            }
                        }
                        .caliGlassCard(strong: true)
                    }

                    // Matka / Journey milestone card (moved from Calendar)
                    if personal.isSectionVisible(.statsJourney) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(lang.t("MATKA 🎂"))
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(CaliTheme.fgDim)
                                Text(journeyDurationLabel())
                                    .font(.title3.weight(.bold).monospacedDigit())
                                    .foregroundStyle(CaliTheme.fgStrong)
                                Text(store.state.settings.startNote.isEmpty
                                     ? "\(lang.t("Aloitettu")) \(CaliDate.formatFi(store.state.settings.startDate))"
                                     : store.state.settings.startNote)
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                            Spacer()
                            Image(systemName: "flame.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(CaliTheme.gold)
                        }
                        .padding(14)
                        .caliGlassTile(radius: 16, accent: CaliTheme.gold)
                    }

                    // Most actionable metrics first: split balance & weight progress
                    if isRegular {
                        HStack(alignment: .top, spacing: 14) {
                            if personal.isSectionVisible(.statsBalance) { balanceCard(summary) }
                            if personal.isSectionVisible(.statsWeight) { weightCard }
                        }
                    } else {
                        if personal.isSectionVisible(.statsBalance) { balanceCard(summary) }
                        if personal.isSectionVisible(.statsWeight) { weightCard }
                    }

                    // 14-Month Bar Chart with goal line + auto-scroll to newest month
                    if personal.isSectionVisible(.statsMonthly) {
                        monthlyTrendCard(summary.months)
                    }

                    // Compact 20-Week Heatmap (tap to edit day!)
                    if personal.isSectionVisible(.statsHeatmap) {
                        heatmapCard(summary)
                    }
                } else if subTab == .body {
                    BodyMetricsPane()
                        .environmentObject(store)
                } else {
                    if isRegular {
                        HStack(alignment: .top, spacing: 14) {
                            VStack(spacing: 14) {
                                personalizationCard
                                settingsCard
                                LocalAccountCard().environmentObject(store)
                                backupSessionCard
                            }
                            NotificationSettingsCard().environmentObject(store)
                        }
                    } else {
                        personalizationCard
                        settingsCard
                        NotificationSettingsCard().environmentObject(store)
                        LocalAccountCard().environmentObject(store)
                        backupSessionCard
                    }
                }
            }
            .caliAdaptiveContainer(isRegular: isRegular)
        }
        .background(CaliTheme.bg)
        .onAppear { syncSettingsDrafts() }
        .onChange(of: store.state.settings) { _, _ in syncSettingsDrafts() }
        .sheet(item: Binding(
            get: { editingHeatmapDateKey.map { IdentifiableString(id: $0) } },
            set: { editingHeatmapDateKey = $0?.id }
        )) { item in
            DayEditorSheet(dateKey: item.id).environmentObject(store)
        }
        .sheet(isPresented: $showAddWeightSheet) {
            WeightEditorSheet(existingIndex: nil).environmentObject(store)
        }
        .sheet(isPresented: $showPersonalizationSheet) {
            PersonalizationSheet().environmentObject(store)
        }
        .sheet(item: Binding(
            get: { editingWeightIndex.map { IdentifiableInt(id: $0) } },
            set: { editingWeightIndex = $0?.id }
        )) { item in
            WeightEditorSheet(existingIndex: item.id).environmentObject(store)
        }
        .fileExporter(
            isPresented: $showExporter,
            document: exportDoc,
            contentType: .json,
            defaultFilename: "cali-backup-\(CaliDate.iso(Date()))"
        ) { result in
            switch result {
            case .success: backupMessage = "Varmuuskopio tallennettu ✓"
            case .failure: backupMessage = "Vienti peruutettiin tai epäonnistui."
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    if let err = store.importBackupJSON(data) {
                        backupMessage = err
                    } else {
                        backupMessage = "Varmuuskopio tuotu ✓"
                    }
                } else {
                    backupMessage = "Tiedoston luku epäonnistui."
                }
            case .failure:
                backupMessage = "Tuonti peruutettiin."
            }
        }
        .alert(L("Nollataanko kaikki tiedot?"), isPresented: $confirmReset) {
            Button(L("Nollaa kaikki"), role: .destructive) { store.resetAllData() }
            Button(L("Peruuta"), role: .cancel) {}
        } message: {
            Text(L("Kaikki treenimerkinnät, painot, muistiinpanot ja kuvat poistetaan tältä laitteelta. Oletustaitopohjat palautetaan."))
        }
    }

    private func syncSettingsDrafts() {
        startDateDraft = CaliDate.parse(store.state.settings.startDate) ?? Date()
        startNoteDraft = store.state.settings.startNote
    }

    private func kpiBox(_ label: String, _ val: String, _ sub: String, _ accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased()).font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
            Text(val).font(.title2.weight(.bold).monospacedDigit()).foregroundStyle(accent)
            Text(sub).font(.system(size: 10.5)).foregroundStyle(CaliTheme.fgDim).lineLimit(1)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .caliGlassTile(radius: 14)
    }

    // MARK: - 14-Month Bar Chart

    private func monthlyTrendCard(_ months: [(label: String, count: Int)]) -> some View {
        let goalMonth = max(4, store.state.settings.weeklyGoal * 4)
        let maxVal = max(goalMonth + 2, months.map(\.count).max() ?? 12)
        let bestVal = months.map(\.count).max() ?? 0
        let barAreaH: CGFloat = 112
        let goalOffset = barAreaH * CGFloat(Double(goalMonth) / Double(maxVal))

        return VStack(alignment: .leading, spacing: 8) {
            Text(lang.t("KUUKAUSITRENDI (TEHDYT TREENIT / KK)"))
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            Text("\(lang.t("Katkoviiva = kuukausitavoite")) (\(goalMonth)/\(lang.t("kk"))) · \(lang.t("Kulta = huippukuukausi"))")
                .font(.caption2)
                .foregroundStyle(CaliTheme.fgDim)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 10) {
                        ForEach(Array(months.enumerated()), id: \.offset) { idx, m in
                            let ratio = max(0.02, Double(m.count) / Double(maxVal))
                            let isBest = m.count > 0 && m.count == bestVal
                            VStack(spacing: 4) {
                                Text(m.count > 0 ? "\(m.count)" : "")
                                    .font(.system(size: 9.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(isBest ? CaliTheme.gold : CaliTheme.fg)
                                    .frame(height: 14)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(isBest ? CaliTheme.gold : (m.count >= goalMonth ? CaliTheme.doneCircle : CaliTheme.todayBlue.opacity(0.85)))
                                    .opacity(m.count > 0 ? 0.92 : 0.2)
                                    .frame(width: 24, height: CGFloat(ratio) * barAreaH)
                                Text(m.label)
                                    .font(.system(size: 9))
                                    .foregroundStyle(CaliTheme.fgDim)
                                    .frame(height: 14)
                            }
                            .id("m-\(idx)")
                        }
                    }
                    .padding(.top, 4)
                    .overlay(alignment: .bottomLeading) {
                        // Monthly goal dashed line positioned cleanly over bars
                        GeometryReader { geo in
                            Path { p in
                                let y = geo.size.height - 18 - goalOffset
                                p.move(to: CGPoint(x: 0, y: y))
                                p.addLine(to: CGPoint(x: geo.size.width, y: y))
                            }
                            .stroke(CaliTheme.todayBlue.opacity(0.65), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        }
                        .allowsHitTesting(false)
                    }
                }
                .onAppear {
                    if !months.isEmpty {
                        proxy.scrollTo("m-\(months.count - 1)", anchor: .trailing)
                    }
                }
            }
        }
        .caliGlassCard()
    }

    // MARK: - 20-Week Heatmap

    private func heatmapCard(_ summary: StatsSummary) -> some View {
        let thisMon = CaliDate.startOfWeekMonday(Date())
        let weeks = 20
        let startMon = CaliDate.cal.date(byAdding: .day, value: -(weeks - 1) * 7, to: thisMon) ?? thisMon

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(lang.t("AKTIIVISUUSKARTTA · VIIMEISET 20 VIIKKOA"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
            }

            HStack(spacing: 10) {
                hmLegend(CaliTheme.doneCircle, "Tehty")
                hmLegend(CaliTheme.gold, "PR ★")
                hmLegend(CaliTheme.restCircle, "Lepo")
                hmLegend(CaliTheme.missCircle, "Ei tehty")
            }

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 4) {
                        VStack(spacing: 4) {
                            Text("").font(.system(size: 9)).frame(height: 12)
                            ForEach(Array(["MA", "", "KE", "", "PE", "", "SU"].enumerated()), id: \.offset) { _, wd in
                                Text(wd).font(.system(size: 8.5)).foregroundStyle(CaliTheme.fgDim).frame(height: 13)
                            }
                        }
                        ForEach(0..<weeks, id: \.self) { w in
                            let weekDate = CaliDate.cal.date(byAdding: .day, value: w * 7, to: startMon) ?? startMon
                            let mIdx = CaliDate.cal.component(.month, from: weekDate) - 1
                            let prevDate = CaliDate.cal.date(byAdding: .day, value: (w - 1) * 7, to: startMon) ?? startMon
                            let showMonth = w == 0 || CaliDate.cal.component(.month, from: prevDate) != (mIdx + 1)

                            VStack(spacing: 4) {
                                Color.clear
                                    .frame(width: 13, height: 12)
                                    .overlay(alignment: .leading) {
                                        if showMonth {
                                            Text(lang.monthShort(mIdx + 1))
                                                .font(.system(size: 8.5, weight: .bold))
                                                .foregroundStyle(CaliTheme.fgDim)
                                                .fixedSize(horizontal: true, vertical: false)
                                        }
                                    }

                                ForEach(0..<7, id: \.self) { d in
                                    let cur = CaliDate.cal.date(byAdding: .day, value: w * 7 + d, to: startMon) ?? startMon
                                    let key = CaliDate.iso(cur)
                                    let e = store.state.days[key]
                                    let fill: Color = {
                                        guard let e else { return Color(red: 0.07, green: 0.07, blue: 0.09) }
                                        if e.workoutType.isDone { return e.pr ? CaliTheme.gold.opacity(0.85) : CaliTheme.doneCircle.opacity(0.75) }
                                        if e.workoutType.isMiss { return CaliTheme.missCircle.opacity(0.48) }
                                        return CaliTheme.restCircle.opacity(0.5)
                                    }()
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(fill)
                                        .frame(width: 13, height: 13)
                                        .onTapGesture {
                                            let lbl = e?.workoutType.label ?? "Ei merkintää"
                                            let notePart = (e?.note.isEmpty == false) ? " — \(e!.note)" : ""
                                            inspectedDay = "\(CaliDate.formatFi(key)) · \(lbl)" + (e?.pr == true ? " ★" : "") + notePart
                                            editingHeatmapDateKey = key
                                        }
                                }
                            }
                            .id("hm-\(w)")
                        }
                    }
                }
                .onAppear {
                    proxy.scrollTo("hm-\(weeks - 1)", anchor: .trailing)
                }
            }

            Text(inspectedDay).font(.caption2).foregroundStyle(CaliTheme.fgDim)
            Text("Yhteensä: \(summary.totalDone) tehty 🟢 · \(summary.totalPr) PR ★ · \(summary.totalMiss) ei 🔴")
                .font(.caption2).foregroundStyle(CaliTheme.fgDim)
        }
        .caliGlassCard()
    }

    private func hmLegend(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).font(.system(size: 10)).foregroundStyle(CaliTheme.fgDim)
        }
    }

    // MARK: - Balance Card

    private func balanceCard(_ summary: StatsSummary) -> some View {
        let items: [WorkoutType] = [.push, .pull, .leg, .legcore, .full, .core, .upper, .skill]
        let maxC = max(1, items.map { summary.typeCounts[$0] ?? 0 }.max() ?? 1)
        let total = max(1, items.reduce(0) { $0 + (summary.typeCounts[$1] ?? 0) })
        let pushC = summary.typeCounts[.push] ?? 0
        let pullC = summary.typeCounts[.pull] ?? 0
        let ratio = pullC > 0 ? String(format: "%.2f : 1", Double(pushC) / Double(pullC)) : "— : 1"
        let diffPP = pushC - pullC
        let hint: String = {
            if diffPP >= 8 { return lang.t("Työntöjä on enemmän kuin vetoja — hyvä painottaa vetoja olkapäiden terveydelle.") }
            if diffPP <= -8 { return lang.t("Vetoja on enemmän kuin työntöjä — loistava pohja HSPU/Push-kehitykselle.") }
            return lang.t("Erinomainen tasapaino työntöjen, vetojen ja jalkojen välillä! 💪")
        }()

        return VStack(alignment: .leading, spacing: 9) {
            Text(lang.t("TREENIJAKAUMA & TASAPAINO"))
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            ForEach(items) { t in
                let c = summary.typeCounts[t] ?? 0
                if c > 0 || t == .push || t == .pull || t == .leg {
                    HStack(spacing: 8) {
                        Text(t.label)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(CaliTheme.color(for: t))
                            .frame(width: 58, alignment: .leading)
                        ProgressView(value: Double(c), total: Double(maxC))
                            .tint(CaliTheme.color(for: t))
                        Text("\(c) (\(Int(round(Double(c) / Double(total) * 100)))%)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(CaliTheme.fg)
                            .frame(width: 68, alignment: .trailing)
                    }
                }
            }
            Text("Push : Pull -suhde  \(ratio)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.fgStrong)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 7))
            Text(hint)
                .font(.caption2)
                .foregroundStyle(CaliTheme.fgDim)
        }
        .caliGlassCard()
    }

    // MARK: - Weight Trend Chart & Editable Log

    private struct IndexedWeight: Identifiable {
        let id: Int
        let w: WeightEntry
    }

    private var weightCard: some View {
        let indexed = store.state.weights.enumerated().map { IndexedWeight(id: $0.offset, w: $0.element) }
        let newestFirst = indexed.sorted { $0.w.date > $1.w.date }
        let chronological = store.state.weights.sorted { $0.date < $1.date }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(lang.t("PAINOKEHITYS & LÄHTÖTILANNE (KG)"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                Button(L("+ Laaja merkintä")) { showAddWeightSheet = true }
                    .buttonStyle(CaliPillButtonStyle())
            }

            if chronological.count >= 2 {
                WeightTrendChart(entries: chronological)
                    .frame(height: 132)
            } else {
                Text(L("Lisää vähintään 2 painomittausta kaaviota varten."))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
            }

            if newestFirst.isEmpty {
                Text(L("Ei vielä painomerkintöjä. Lisää ensimmäinen alta!"))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
            } else {
                ForEach(newestFirst) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(String(format: "%.1f kg", item.w.kg))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(CaliTheme.fgStrong)
                            Text(CaliDate.formatFi(item.w.date))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Button(L("Muokkaa")) { editingWeightIndex = item.id }
                                .buttonStyle(CaliPillButtonStyle())
                        }
                        if !item.w.note.isEmpty {
                            Text(item.w.note)
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fg)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text("Ei muistiinpanoa — napauta Muokkaa lisätäksesi fyysisen kunnon tiedot.")
                                .font(.caption2)
                                .italic()
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                    .padding(9)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(CaliTheme.border, lineWidth: 1))
                }
            }

            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    DatePicker("", selection: $newWeightDate, displayedComponents: .date)
                        .labelsHidden()
                    TextField("kg", text: $newWeightText)
                        .keyboardType(.decimalPad)
                        .frame(width: 68)
                        .padding(7).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 7))
                    Spacer()
                    Button(L("+ Lisää")) { addQuickWeight() }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
                TextField(lang.t("Huomio / fyysinen kunto (valinnainen)"), text: $newWeightNote)
                    .font(.caption)
                    .padding(8).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 7))
            }
        }
        .caliGlassCard()
    }

    private func addQuickWeight() {
        let clean = newWeightText.replacingOccurrences(of: ",", with: ".")
        guard let kg = Double(clean), kg >= 30, kg <= 250 else { return }
        store.mutate { s in
            s.weights.append(
                WeightEntry(
                    date: CaliDate.iso(newWeightDate),
                    kg: (kg * 10).rounded() / 10,
                    note: String(newWeightNote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1500))
                )
            )
        }
        newWeightText = ""
        newWeightNote = ""
        newWeightDate = Date()
    }

    // MARK: - Personalization Card

    private var personalizationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L("OMA NÄKYMÄ & PIILOTUS"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    Text(L("Piilota tarpeettomat kortit, välilehdet, liikkeet tai ohjelmat henkilökohtaiseen käyttöön."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }
                Spacer()
                Button(L("Muokkaa")) {
                    showPersonalizationSheet = true
                }
                .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            Toggle(L("Näytä pikamuokkaus & silmä-napit korteissa"), isOn: $personal.prefs.quickHideControls)
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.fgStrong)
                .tint(CaliTheme.gold)

            if personal.totalHiddenCount > 0 {
                Text("Piilotettuja kohteita: \(personal.totalHiddenCount) kpl")
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.gold)
            }
        }
        .caliGlassCard(accent: CaliTheme.gold, strong: true)
    }

    // MARK: - Settings & Rotation Editor

    private var settingsCard: some View {
        let rot = store.state.settings.rotation.isEmpty ? ["push", "pull", "leg"] : store.state.settings.rotation

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(lang.t("ASETUKSET & TREENIKIERTO"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                if settingsSavedFlash {
                    Text(L("Tallennettu ✓")).font(.caption2.weight(.semibold)).foregroundStyle(CaliTheme.doneCircle)
                }
            }

            Stepper("\(lang.t("Viikkotavoite")): \(store.state.settings.weeklyGoal) \(lang.t("treeniä / vko"))", value: Binding(
                get: { store.state.settings.weeklyGoal },
                set: { val in store.mutate { $0.settings.weeklyGoal = min(7, max(1, val)) } }
            ), in: 1...7)
            .font(.subheadline)
            .foregroundStyle(CaliTheme.fgStrong)

            DatePicker(lang.t("Aloituspäivä / vuosipäivä"), selection: $startDateDraft, displayedComponents: .date)
                .font(.subheadline)
                .foregroundStyle(CaliTheme.fgStrong)

            VStack(alignment: .leading, spacing: 4) {
                Text(L("Motivaatioteksti"))
                    .font(.caption2).foregroundStyle(CaliTheme.fgDim)
                TextField(L("Oma motivaatioteksti (tyhjä = vaihtuva)"), text: $startNoteDraft)
                    .font(.subheadline)
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(8)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            HStack {
                Spacer()
                Button(lang.t("Tallenna asetukset")) {
                    store.mutate { s in
                        s.settings.startDate = CaliDate.iso(startDateDraft)
                        s.settings.startNote = String(startNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(160))
                    }
                    settingsSavedFlash = true
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        settingsSavedFlash = false
                    }
                }
                .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            Divider().overlay(CaliTheme.border)

            VStack(alignment: .leading, spacing: 8) {
                Text(L("TREENIKIERTO (SEURAAVA TREENI -EHDOTUS)"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(rot.enumerated()), id: \.offset) { idx, raw in
                            if idx > 0 {
                                Text("→").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                            }
                            let wt = WorkoutType(rawValue: raw) ?? .push
                            Button {
                                guard rot.count > 1 else { return }
                                store.mutate { s in
                                    var next = s.settings.rotation
                                    if idx < next.count { next.remove(at: idx) }
                                    s.settings.rotation = next.isEmpty ? ["push", "pull", "leg"] : next
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(wt.label)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(CaliTheme.color(for: wt))
                                    if rot.count > 1 {
                                        Text("×").font(.caption2).foregroundStyle(CaliTheme.fgDim)
                                    }
                                }
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(CaliTheme.color(for: wt).opacity(0.14))
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(CaliTheme.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 6) {
                    Picker(L("Lisää"), selection: $rotAddType) {
                        ForEach(WorkoutType.workoutCases) { wt in
                            Text(wt.label).tag(wt)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    Button(L("+ Lisää kiertoon")) {
                        store.mutate { s in
                            if s.settings.rotation.count < 14 {
                                s.settings.rotation.append(rotAddType.rawValue)
                            }
                        }
                    }
                    .buttonStyle(CaliPillButtonStyle())

                    Button(L("Oletus")) {
                        store.mutate { $0.settings.rotation = ["push", "pull", "leg"] }
                    }
                    .buttonStyle(CaliPillButtonStyle())
                }
            }
        }
        .caliGlassCard()
    }

    // MARK: - Backup & Session Card

    private var backupSessionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(lang.t("TIEDOT & VARMUUSKOPIO"))
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)

            Text(lang.t("Kaikki tietosi tallennetaan paikallisesti tälle laitteelle. Voit viedä ja tuoda varmuuskopion JSON-tiedostona."))
                .font(.caption)
                .foregroundStyle(CaliTheme.fgDim)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 125), spacing: 8)], spacing: 8) {
                Button(lang.t("Varmuuskopio (JSON)")) {
                    if let data = store.exportBackupJSON() {
                        exportDoc = CaliBackupDocument(data: data)
                        showExporter = true
                    }
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(CaliPillButtonStyle(primary: true))

                Button(lang.t("Tuo JSON")) { showImporter = true }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(CaliPillButtonStyle())

                Button(lang.t("Nollaa tiedot")) { confirmReset = true }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(CaliPillButtonStyle())
            }

            if !backupMessage.isEmpty {
                Text(backupMessage).font(.caption).foregroundStyle(CaliTheme.fg)
            }
        }
        .caliGlassCard()
    }

    // MARK: - Stats Computation

    struct StatsSummary {
        var totalDone = 0
        var totalMiss = 0
        var totalPr = 0
        var done30 = 0
        var pct30 = 0
        var pct90 = 0
        var avgPerWeek = 0.0
        var bestStreak = 0
        var curStreak = 0
        var weightDelta = "Lisää painomerkintä"
        var typeCounts: [WorkoutType: Int] = [:]
        var months: [(label: String, count: Int)] = []
    }

    private func journeyDurationLabel() -> String {
        guard let start = CaliDate.parse(store.state.settings.startDate) else { return "–" }
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: start, to: Date())
        let y = comps.year ?? 0
        let m = comps.month ?? 0
        let d = comps.day ?? 0
        if y > 0 && m > 0 { return "\(y) v \(m) kk" }
        if y > 0 { return "\(y) v" }
        if m > 0 { return "\(m) kk \(d) pv" }
        return "\(max(1, d)) pv"
    }

    private func computeStats() -> StatsSummary {
        var out = StatsSummary()
        let today = Date()
        let todayMid = CaliDate.cal.startOfDay(for: today)
        let goal = max(1, store.state.settings.weeklyGoal)
        var weekCounts: [String: Int] = [:]
        var done90 = 0

        for (k, v) in store.state.days {
            let wt = v.workoutType
            if wt.isDone {
                out.totalDone += 1
                out.typeCounts[wt, default: 0] += 1
                if let dt = CaliDate.parse(k) {
                    let diff = CaliDate.cal.dateComponents([.day], from: dt, to: todayMid).day ?? 999
                    if diff >= 0 && diff < 30 { out.done30 += 1 }
                    if diff >= 0 && diff < 90 { done90 += 1 }
                    let wk = CaliDate.iso(CaliDate.startOfWeekMonday(dt))
                    weekCounts[wk, default: 0] += 1
                }
            }
            if wt.isMiss { out.totalMiss += 1 }
            if v.pr { out.totalPr += 1 }
        }

        out.pct30 = Int(round(Double(out.done30) / 30.0 * 100))
        out.pct90 = Int(round(Double(done90) / 90.0 * 100))
        out.avgPerWeek = Double(out.totalDone) / Double(max(1, weekCounts.count))

        let sortedWeeks = weekCounts.keys.sorted()
        if let firstStr = sortedWeeks.first, var cursor = CaliDate.parse(firstStr) {
            let endMon = CaliDate.startOfWeekMonday(today)
            var run = 0
            while cursor <= endMon {
                let c = weekCounts[CaliDate.iso(cursor)] ?? 0
                if c >= goal {
                    run += 1
                    if run > out.bestStreak { out.bestStreak = run }
                } else if cursor < endMon {
                    run = 0
                }
                cursor = CaliDate.cal.date(byAdding: .day, value: 7, to: cursor) ?? endMon.addingTimeInterval(86400)
            }
            out.curStreak = run
        }

        let sortedW = store.state.weights.sorted(by: { $0.date < $1.date })
        if let first = sortedW.first, let last = sortedW.last, sortedW.count >= 2 {
            let d = last.kg - first.kg
            out.weightDelta = String(format: "Paino: %.1f kg (%+.1f kg)", last.kg, d)
        } else if let only = sortedW.first {
            out.weightDelta = String(format: "Paino: %.1f kg", only.kg)
        }

        var months: [(String, Int)] = []
        for i in stride(from: 13, through: 0, by: -1) {
            if let d = CaliDate.cal.date(byAdding: .month, value: -i, to: today) {
                let y = CaliDate.cal.component(.year, from: d)
                let m = CaliDate.cal.component(.month, from: d)
                let pref = String(format: "%04d-%02d-", y, m)
                let c = store.state.days.filter { $0.key.hasPrefix(pref) && $0.value.workoutType.isDone }.count
                months.append(("\(CaliDate.monthsShort[m - 1]) \(String(y).suffix(2))", c))
            }
        }
        out.months = months
        return out
    }
}

struct IdentifiableInt: Identifiable {
    let id: Int
}

// MARK: - Weight Trend Line Chart (native Canvas matching web SVG)

struct WeightTrendChart: View {
    let entries: [WeightEntry]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let padL: CGFloat = 30
            let padR: CGFloat = 16
            let padT: CGFloat = 20
            let padB: CGFloat = 22
            let cw = max(1, w - padL - padR)
            let ch = max(1, h - padT - padB)

            let kgs = entries.map(\.kg)
            let minKg = floor((kgs.min() ?? 65) - 2)
            let maxKg = ceil((kgs.max() ?? 80) + 2)
            let span = max(1.0, maxKg - minKg)

            let pts: [(CGPoint, WeightEntry)] = entries.enumerated().map { idx, e in
                let x = padL + (entries.count > 1 ? CGFloat(idx) / CGFloat(entries.count - 1) * cw : cw / 2)
                let y = padT + ch - CGFloat((e.kg - minKg) / span) * ch
                return (CGPoint(x: x, y: y), e)
            }

            ZStack {
                Canvas { ctx, _ in
                    // 3 horizontal gridlines
                    for i in 0...2 {
                        let frac = CGFloat(i) / 2.0
                        let y = padT + ch - frac * ch
                        var line = Path()
                        line.move(to: CGPoint(x: padL, y: y))
                        line.addLine(to: CGPoint(x: w - padR, y: y))
                        ctx.stroke(line, with: .color(Color(red: 0.11, green: 0.11, blue: 0.14)), lineWidth: 1)
                    }

                    // Connecting trend line
                    if pts.count >= 2 {
                        var path = Path()
                        path.move(to: pts[0].0)
                        for p in pts.dropFirst() {
                            path.addLine(to: p.0)
                        }
                        ctx.stroke(path, with: .color(CaliTheme.todayBlue), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                    }

                    // Gold-bordered points
                    for (pt, _) in pts {
                        let rect = CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)
                        ctx.fill(Path(ellipseIn: rect), with: .color(.black))
                        ctx.stroke(Path(ellipseIn: rect), with: .color(CaliTheme.gold), lineWidth: 2)
                    }
                }

                // Axis labels
                ForEach(0..<3, id: \.self) { i in
                    let val = minKg + (span / 2.0) * Double(i)
                    let y = padT + ch - (CGFloat(i) / 2.0) * ch
                    Text("\(Int(round(val)))")
                        .font(.system(size: 9).monospacedDigit())
                        .foregroundStyle(CaliTheme.fgDim)
                        .position(x: 13, y: y)
                }

                // Point value & date labels (skip crowded middle labels if many points)
                let step = max(1, Int(ceil(Double(pts.count) / 6.0)))
                ForEach(Array(pts.enumerated()), id: \.offset) { idx, pair in
                    if idx == 0 || idx == pts.count - 1 || idx % step == 0 {
                        Text(String(format: "%.1f", pair.1.kg))
                            .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgStrong)
                            .position(x: pair.0.x, y: max(9, pair.0.y - 12))

                        let shortDate = pair.1.date.count >= 7
                            ? "\(pair.1.date.dropFirst(5).prefix(2))/\(pair.1.date.dropFirst(2).prefix(2))"
                            : pair.1.date
                        Text(shortDate)
                            .font(.system(size: 8.5).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgDim)
                            .position(x: pair.0.x, y: h - 8)
                    }
                }
            }
        }
    }
}

// MARK: - Weight Editor Sheet (Add / Edit / Delete)

struct WeightEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    let existingIndex: Int?

    @State private var date = Date()
    @State private var kgText = ""
    @State private var note = ""
    @State private var confirmDelete = false

    private var isValid: Bool {
        let clean = kgText.replacingOccurrences(of: ",", with: ".")
        guard let kg = Double(clean) else { return false }
        return kg >= 30 && kg <= 250
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Mittaus")) {
                    DatePicker("Päivämäärä", selection: $date, displayedComponents: .date)
                    TextField("Paino (kg, esim. 72.0)", text: $kgText)
                        .keyboardType(.decimalPad)
                }
                Section("Muistiinpano (paino & fyysinen lähtötilanne)") {
                    TextEditor(text: $note)
                        .frame(minHeight: 140)
                    HStack {
                        Spacer()
                        Text("\(min(1500, note.count)) / 1500")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                }
                if existingIndex != nil {
                    Section {
                        Button(L("Poista merkintä"), role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle(existingIndex == nil ? "Lisää painomerkintä" : "Muokkaa painomerkintää")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Tallenna")) { save() }
                        .fontWeight(.semibold)
                        .disabled(!isValid)
                }
            }
            .alert("Poistetaanko tämä painomerkintä?", isPresented: $confirmDelete) {
                Button(L("Poista"), role: .destructive) {
                    if let idx = existingIndex, idx < store.state.weights.count {
                        store.mutate { $0.weights.remove(at: idx) }
                    }
                    dismiss()
                }
                Button(L("Peruuta"), role: .cancel) {}
            }
            .onAppear {
                if let idx = existingIndex, idx < store.state.weights.count {
                    let w = store.state.weights[idx]
                    date = CaliDate.parse(w.date) ?? Date()
                    kgText = String(format: "%.1f", w.kg)
                    note = w.note
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let clean = kgText.replacingOccurrences(of: ",", with: ".")
        guard let kg = Double(clean), kg >= 30, kg <= 250 else { return }
        let entry = WeightEntry(
            date: CaliDate.iso(date),
            kg: (kg * 10).rounded() / 10,
            note: String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1500))
        )
        store.mutate { s in
            if let idx = existingIndex, idx < s.weights.count {
                s.weights[idx] = entry
            } else {
                s.weights.append(entry)
            }
        }
        dismiss()
    }
}

// MARK: - Notifications Settings Card & Sheet

struct NotificationSettingsCard: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var notif = NotificationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @State private var customMessageDraft: String = ""
    @FocusState private var customMsgFocused: Bool

    private let weekdayLabels: [(Int, String)] = [
        (1, "MA"), (2, "TI"), (3, "KE"), (4, "TO"), (5, "PE"), (6, "LA"), (7, "SU")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label(lang.t("ILMOITUKSET & MUISTUTUKSET"), systemImage: "bell.badge")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                Text(lang.t(notif.authStatusLabel))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(notif.authStatus == .authorized ? CaliTheme.doneCircle : CaliTheme.gold)
            }

            if notif.authStatus == .denied {
                HStack {
                    Text(L("Ilmoitukset on estetty iOS-asetuksista."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.missCircle)
                    Spacer()
                    Button(L("Avaa Asetukset")) { notif.openSystemSettings() }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
            } else if notif.authStatus == .notDetermined {
                Button(L("Salli ilmoitukset")) {
                    Task {
                        let ok = await notif.requestAuthorization()
                        if ok { await notif.rescheduleAll(for: store.state) }
                    }
                }
                .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            // 1. Workout reminder
            VStack(alignment: .leading, spacing: 8) {
                Toggle(lang.t("Treenimuistutus"), isOn: Binding(
                    get: { notif.prefs.workoutEnabled },
                    set: { v in notif.updatePrefs(state: store.state) { $0.workoutEnabled = v } }
                ))
                .font(.subheadline.weight(.semibold))
                .tint(CaliTheme.doneCircle)
                .foregroundStyle(CaliTheme.fgStrong)

                if notif.prefs.workoutEnabled {
                    DatePicker(lang.t("Kellonaika"), selection: timeBinding(
                        hour: { notif.prefs.workoutHour },
                        minute: { notif.prefs.workoutMinute },
                        set: { h, m in notif.updatePrefs(state: store.state) { $0.workoutHour = h; $0.workoutMinute = m } }
                    ), displayedComponents: .hourAndMinute)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)

                    HStack(spacing: 5) {
                        ForEach(weekdayLabels, id: \.0) { item in
                            let on = notif.prefs.workoutDays.contains(item.0)
                            Button(item.1) {
                                notif.updatePrefs(state: store.state) { p in
                                    if p.workoutDays.contains(item.0) {
                                        p.workoutDays.removeAll { $0 == item.0 }
                                    } else {
                                        p.workoutDays.append(item.0)
                                        p.workoutDays.sort()
                                    }
                                }
                            }
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(on ? CaliTheme.fgStrong : CaliTheme.fgDim)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(on ? CaliTheme.doneCircle.opacity(0.22) : CaliTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(on ? CaliTheme.doneCircle : CaliTheme.border, lineWidth: 1))
                        }
                    }

                    Toggle(lang.t("Eri kellonaika eri päiville"), isOn: Binding(
                        get: { notif.prefs.perDayScheduleEnabled },
                        set: { v in notif.updatePrefs(state: store.state) { $0.perDayScheduleEnabled = v } }
                    ))
                    .font(.caption)
                    .tint(CaliTheme.todayBlue)
                    .foregroundStyle(CaliTheme.fg)

                    if notif.prefs.perDayScheduleEnabled {
                        VStack(spacing: 5) {
                            ForEach(weekdayLabels.filter { notif.prefs.workoutDays.contains($0.0) }, id: \.0) { item in
                                let key = String(item.0)
                                DatePicker(item.1, selection: timeBinding(
                                    hour: { notif.prefs.workoutTime(for: item.0).hour },
                                    minute: { notif.prefs.workoutTime(for: item.0).minute },
                                    set: { h, m in
                                        notif.updatePrefs(state: store.state) {
                                            $0.perDayTimes[key] = DayScheduleTime(hour: h, minute: m)
                                        }
                                    }
                                ), displayedComponents: .hourAndMinute)
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fgStrong)
                            }
                        }
                        .padding(8)
                        .background(CaliTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }

                    Toggle(lang.t("Ohita jos tänään jo kirjattu"), isOn: Binding(
                        get: { notif.prefs.skipIfLoggedToday },
                        set: { v in notif.updatePrefs(state: store.state) { $0.skipIfLoggedToday = v } }
                    ))
                    .font(.caption)
                    .tint(CaliTheme.todayBlue)
                    .foregroundStyle(CaliTheme.fg)

                    Toggle(lang.t("Vaihtuvat motivaatioviestit"), isOn: Binding(
                        get: { notif.prefs.motivationalQuotesEnabled },
                        set: { v in notif.updatePrefs(state: store.state) { $0.motivationalQuotesEnabled = v } }
                    ))
                    .font(.caption)
                    .tint(CaliTheme.gold)
                    .foregroundStyle(CaliTheme.fg)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            HStack(spacing: 6) {
                                TextField(lang.t("Oma motivaatioteksti (tyhjä = vaihtuva)"), text: $customMessageDraft)
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.fgStrong)
                                    .focused($customMsgFocused)
                                    .submitLabel(.done)
                                    .onSubmit { commitCustomMessage(silent: false) }
                                    .onChange(of: customMsgFocused) { _, focused in
                                        if !focused { commitCustomMessage(silent: true) }
                                    }

                                if !customMessageDraft.isEmpty {
                                    Button {
                                        customMessageDraft = ""
                                        commitCustomMessage(silent: false)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundStyle(CaliTheme.fgDim)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Tyhjennä oma teksti")
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .background(CaliTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(customMsgFocused ? CaliTheme.gold.opacity(0.75) : CaliTheme.border, lineWidth: 1)
                            )

                            let dirty = customMessageDraft.trimmingCharacters(in: .whitespacesAndNewlines) != notif.prefs.customMessage
                            Button(dirty ? "Tallenna" : "OK") {
                                customMsgFocused = false
                                commitCustomMessage(silent: false)
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: dirty))
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(CaliMotivation.quickPresets, id: \.label) { preset in
                                    let isActive = notif.prefs.customMessage == preset.text
                                    Button(preset.label) {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        customMessageDraft = preset.text
                                        customMsgFocused = false
                                        commitCustomMessage(silent: false)
                                    }
                                    .font(.system(size: 10.5, weight: isActive ? .semibold : .medium))
                                    .foregroundStyle(isActive ? CaliTheme.fgStrong : CaliTheme.fg)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(isActive ? CaliTheme.gold.opacity(0.18) : CaliTheme.card)
                                    .clipShape(Capsule(style: .continuous))
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .stroke(isActive ? CaliTheme.gold.opacity(0.7) : CaliTheme.border, lineWidth: 1)
                                    )
                                }
                            }
                        }

                        let previewBody = previewWorkoutBody()
                        HStack(alignment: .top, spacing: 5) {
                            Image(systemName: "text.bubble")
                                .font(.system(size: 10))
                                .foregroundStyle(CaliTheme.gold)
                                .padding(.top, 1.5)
                            Text("\(lang.t("Esikatselu")): \(previewBody)")
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(CaliTheme.card.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }
            .padding(10)
            .background(CaliTheme.card2)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            // 1b. Sound & Snooze options
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.t("Ilmoitusääni"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text(lang.t("Käytössä kaikissa muistutuksissa ja torkuissa."))
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                    Button {
                        notif.prefs.soundChoice.playPreview()
                    } label: {
                        Label(lang.t("Kuuntele"), systemImage: "speaker.wave.2.fill")
                            .font(.caption2.weight(.semibold))
                    }
                    .buttonStyle(CaliPillButtonStyle())
                }

                Menu {
                    ForEach(NotificationSoundChoice.allCases) { choice in
                        Button {
                            notif.updatePrefs(state: store.state) { $0.soundChoice = choice }
                            choice.playPreview()
                            notif.statusNote = "Ilmoitusääni vaihdettu: \(choice.label)"
                        } label: {
                            if notif.prefs.soundChoice == choice {
                                Label(choice.label, systemImage: "checkmark")
                            } else {
                                Text(choice.label)
                            }
                        }
                    }
                } label: {
                    HStack {
                        Text(notif.prefs.soundChoice.label)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(CaliTheme.fgStrong)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(CaliTheme.border, lineWidth: 1)
                    )
                }

                Divider().overlay(CaliTheme.border)

                HStack {
                    Text(lang.t("Torkku (Snooze)"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text(notif.prefs.snoozeMinutes == 0 ? lang.t("Pois") : "\(notif.prefs.snoozeMinutes) min")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(notif.prefs.snoozeMinutes == 0 ? CaliTheme.fgDim : CaliTheme.gold)
                }

                HStack(spacing: 5) {
                    ForEach(CaliMotivation.snoozeOptions, id: \.minutes) { opt in
                        let on = notif.prefs.snoozeMinutes == opt.minutes
                        Button(opt.shortLabel) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            notif.updatePrefs(state: store.state) {
                                $0.snoozeMinutes = opt.minutes
                                if opt.minutes == 0 {
                                    $0.autoSnoozeRepeat = false
                                }
                            }
                        }
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(on ? CaliTheme.fgStrong : CaliTheme.fgDim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6.5)
                        .background(on ? CaliTheme.gold.opacity(0.20) : CaliTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .stroke(on ? CaliTheme.gold : CaliTheme.border, lineWidth: 1)
                        )
                    }
                }

                if notif.prefs.snoozeMinutes > 0 {
                    let secondary = CaliMotivation.secondarySnoozeMinutes(for: notif.prefs.snoozeMinutes)
                    Toggle("\(lang.t("Automaattinen uusintamuistutus")) (+\(notif.prefs.snoozeMinutes) min)", isOn: Binding(
                        get: { notif.prefs.autoSnoozeRepeat },
                        set: { v in notif.updatePrefs(state: store.state) { $0.autoSnoozeRepeat = v } }
                    ))
                    .font(.caption)
                    .tint(CaliTheme.gold)
                    .foregroundStyle(CaliTheme.fg)

                    Text("Paina ilmoitusta pitkään → Torkuta \(notif.prefs.snoozeMinutes) min / \(secondary) min tai Kirjaa treeni.")
                        .font(.caption2)
                        .foregroundStyle(CaliTheme.fgDim)
                } else {
                    Text("Torkkupainikkeet ovat pois käytöstä ilmoituksissa.")
                        .font(.caption2)
                        .foregroundStyle(CaliTheme.fgDim)
                }
            }
            .padding(10)
            .background(CaliTheme.card2)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            // 2. Weekly goal check-in
            VStack(alignment: .leading, spacing: 6) {
                Toggle(lang.t("Sunnuntain viikkotavoitetarkistus"), isOn: Binding(
                    get: { notif.prefs.weeklyGoalReminderEnabled },
                    set: { v in notif.updatePrefs(state: store.state) { $0.weeklyGoalReminderEnabled = v } }
                ))
                .font(.subheadline.weight(.semibold))
                .tint(CaliTheme.gold)
                .foregroundStyle(CaliTheme.fgStrong)

                if notif.prefs.weeklyGoalReminderEnabled {
                    Text("Muistuttaa sunnuntaina vain jos viikkotavoite (\(store.state.settings.weeklyGoal)/vko) ei ole vielä täynnä.")
                        .font(.caption2)
                        .foregroundStyle(CaliTheme.fgDim)
                    DatePicker("Kellonaika (Su)", selection: timeBinding(
                        hour: { notif.prefs.weeklyGoalHour },
                        minute: { notif.prefs.weeklyGoalMinute },
                        set: { h, m in notif.updatePrefs(state: store.state) { $0.weeklyGoalHour = h; $0.weeklyGoalMinute = m } }
                    ), displayedComponents: .hourAndMinute)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)
                }
            }
            .padding(10)
            .background(CaliTheme.card2)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            // 3. Meal reminders
            VStack(alignment: .leading, spacing: 6) {
                Toggle(lang.t("Ravintomuistutukset (Aamu / Lämmin / Ilta)"), isOn: Binding(
                    get: { notif.prefs.mealRemindersEnabled },
                    set: { v in notif.updatePrefs(state: store.state) { $0.mealRemindersEnabled = v } }
                ))
                .font(.subheadline.weight(.semibold))
                .tint(CaliTheme.doneCircle)
                .foregroundStyle(CaliTheme.fgStrong)

                if notif.prefs.mealRemindersEnabled {
                    DatePicker("🍳 Aamu", selection: timeBinding(
                        hour: { notif.prefs.morningHour },
                        minute: { notif.prefs.morningMinute },
                        set: { h, m in notif.updatePrefs(state: store.state) { $0.morningHour = h; $0.morningMinute = m } }
                    ), displayedComponents: .hourAndMinute)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)

                    DatePicker("🍗 Lämmin", selection: timeBinding(
                        hour: { notif.prefs.warmHour },
                        minute: { notif.prefs.warmMinute },
                        set: { h, m in notif.updatePrefs(state: store.state) { $0.warmHour = h; $0.warmMinute = m } }
                    ), displayedComponents: .hourAndMinute)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)

                    DatePicker("🌙 Ilta", selection: timeBinding(
                        hour: { notif.prefs.eveningHour },
                        minute: { notif.prefs.eveningMinute },
                        set: { h, m in notif.updatePrefs(state: store.state) { $0.eveningHour = h; $0.eveningMinute = m } }
                    ), displayedComponents: .hourAndMinute)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)
                }
            }
            .padding(10)
            .background(CaliTheme.card2)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            HStack(spacing: 8) {
                Button(lang.t("Lähetä testi-ilmoitus (3 s)")) {
                    commitCustomMessage(silent: true)
                    Task { await notif.sendTestNotification(for: store.state) }
                }
                .buttonStyle(CaliPillButtonStyle(primary: true))
                Spacer()
            }

            if !notif.statusNote.isEmpty {
                Text(notif.statusNote).font(.caption2).foregroundStyle(CaliTheme.fgDim)
            }
        }
        .caliGlassCard()
        .onAppear { customMessageDraft = notif.prefs.customMessage }
        .onDisappear { commitCustomMessage(silent: true) }
    }

    private func previewWorkoutBody() -> String {
        notif.resolvedWorkoutBody(for: store.state, customOverride: customMessageDraft)
    }

    private func commitCustomMessage(silent: Bool) {
        let clean = String(customMessageDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        if clean != customMessageDraft {
            customMessageDraft = clean
        }
        let changed = clean != notif.prefs.customMessage
        if changed {
            notif.updatePrefs(state: store.state) { $0.customMessage = clean }
        }
        if !silent {
            notif.statusNote = clean.isEmpty
                ? "Käytössä vaihtuvat motivaatioviestit ✓"
                : "Oma motivaatioteksti tallennettu ✓"
        }
    }

    private func timeBinding(hour: @escaping () -> Int, minute: @escaping () -> Int, set: @escaping (Int, Int) -> Void) -> Binding<Date> {
        Binding(
            get: {
                CaliDate.cal.date(from: DateComponents(hour: hour(), minute: minute())) ?? Date()
            },
            set: { newDate in
                let comps = CaliDate.cal.dateComponents([.hour, .minute], from: newDate)
                set(comps.hour ?? 17, comps.minute ?? 0)
            }
        )
    }
}

struct NotificationSettingsSheet: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                NotificationSettingsCard()
                    .environmentObject(store)
                    .padding(14)
            }
            .background(CaliTheme.bg)
            .navigationTitle(lang.t("Ilmoitukset"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("Valmis")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - JSON Backup Document

struct CaliBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Body Metrics Pane (Kehon mitat — OLED black & minimal)

private enum BodyMetricField: String, CaseIterable, Identifiable {
    case heightCm = "Pituus"
    case bodyFatPct = "Rasva"
    case neckCm = "Niska"
    case chestCm = "Rinta"
    case waistCm = "Vyötärö"
    case hipsCm = "Lonkat"
    case bicepsLeftCm = "Hauis (Vasen)"
    case bicepsRightCm = "Hauis (Oikea)"
    case thighLeftCm = "Reisi (Vasen)"
    case thighRightCm = "Reisi (Oikea)"
    case calfLeftCm = "Pohje (Vasen)"
    case calfRightCm = "Pohje (Oikea)"

    var id: String { rawValue }

    var unit: String {
        self == .bodyFatPct ? "%" : "cm"
    }

    var icon: String {
        switch self {
        case .heightCm: "ruler"
        case .bodyFatPct: "percent"
        case .neckCm: "person.crop.circle"
        case .chestCm: "figure.core.training"
        case .waistCm: "arrow.left.and.right"
        case .hipsCm: "figure.stand"
        case .bicepsLeftCm, .bicepsRightCm: "figure.boxing"
        case .thighLeftCm, .thighRightCm: "figure.run"
        case .calfLeftCm, .calfRightCm: "figure.walk"
        }
    }

    func value(in m: BodyMetrics) -> Double? {
        switch self {
        case .heightCm: m.heightCm
        case .bodyFatPct: m.bodyFatPct
        case .neckCm: m.neckCm
        case .chestCm: m.chestCm
        case .waistCm: m.waistCm
        case .hipsCm: m.hipsCm
        case .bicepsLeftCm: m.bicepsLeftCm
        case .bicepsRightCm: m.bicepsRightCm
        case .thighLeftCm: m.thighLeftCm
        case .thighRightCm: m.thighRightCm
        case .calfLeftCm: m.calfLeftCm
        case .calfRightCm: m.calfRightCm
        }
    }

    func set(_ val: Double?, in m: inout BodyMetrics) {
        switch self {
        case .heightCm: m.heightCm = val
        case .bodyFatPct: m.bodyFatPct = val
        case .neckCm: m.neckCm = val
        case .chestCm: m.chestCm = val
        case .waistCm: m.waistCm = val
        case .hipsCm: m.hipsCm = val
        case .bicepsLeftCm: m.bicepsLeftCm = val
        case .bicepsRightCm: m.bicepsRightCm = val
        case .thighLeftCm: m.thighLeftCm = val
        case .thighRightCm: m.thighRightCm = val
        case .calfLeftCm: m.calfLeftCm = val
        case .calfRightCm: m.calfRightCm = val
        }
    }
}

struct BodyMetricsPane: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @State private var editingField: BodyMetricField?
    @State private var draftText = ""

    private var metrics: BodyMetrics {
        store.state.bodyMetrics ?? BodyMetrics()
    }

    private var latestWeight: String {
        if let last = store.state.weights.sorted(by: { $0.date < $1.date }).last {
            return String(format: "%.1f kg", last.kg)
        }
        return "– kg"
    }

    var body: some View {
        VStack(spacing: 12) {
            // General
            VStack(alignment: .leading, spacing: 8) {
                Text(lang.t("YLEISET TIEDOT"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)

                metricRow(.heightCm)
                metricRow(.bodyFatPct)

                HStack(spacing: 12) {
                    Image(systemName: "scalemass")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(CaliTheme.gold)
                        .frame(width: 32, height: 32)
                        .background(CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Text(lang.t("Paino"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text(latestWeight)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(CaliTheme.gold)
                }
                .padding(.vertical, 4)
            }
            .caliGlassCard(strong: true)

            // Upper body
            metricSection("YLÄVARTALO", fields: [.neckCm, .chestCm, .waistCm, .hipsCm])

            // Arms
            metricSection("HAUIKSET", fields: [.bicepsLeftCm, .bicepsRightCm])

            // Legs
            metricSection("REIDET & POHKEET", fields: [.thighLeftCm, .thighRightCm, .calfLeftCm, .calfRightCm])
        }
        .sheet(item: $editingField) { field in
            NavigationStack {
                VStack(spacing: 16) {
                    Text(field.rawValue)
                        .font(.headline)
                        .foregroundStyle(CaliTheme.fgStrong)

                    HStack(spacing: 8) {
                        TextField("0.0", text: $draftText)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .multilineTextAlignment(.center)
                            .padding(12)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.gold.opacity(0.5), lineWidth: 1))
                        Text(field.unit)
                            .font(.headline)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    .frame(maxWidth: 220)

                    HStack(spacing: 10) {
                        Button(L("Tyhjennä"), role: .destructive) {
                            saveField(field, value: nil)
                            editingField = nil
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: false))

                        Button(L("Tallenna")) {
                            let parsed = Double(draftText.replacingOccurrences(of: ",", with: "."))
                            saveField(field, value: parsed)
                            editingField = nil
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                    }
                    Spacer()
                }
                .padding(20)
                .background(CaliTheme.bg)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L("Sulje")) { editingField = nil }
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                }
            }
            .presentationDetents([.height(260)])
            .presentationDragIndicator(.visible)
        }
    }

    private func metricSection(_ title: String, fields: [BodyMetricField]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(lang.t(title))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            ForEach(fields) { f in
                metricRow(f)
            }
        }
        .caliGlassCard()
    }

    private func metricRow(_ field: BodyMetricField) -> some View {
        let val = field.value(in: metrics)
        let formatted: String = {
            guard let val else { return "– \(field.unit)" }
            let str = val.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", val) : String(format: "%.1f", val)
            return "\(str) \(field.unit)"
        }()

        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            draftText = val.map { $0.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", $0) : String(format: "%.1f", $0) } ?? ""
            editingField = field
        } label: {
            HStack(spacing: 12) {
                Image(systemName: field.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(val != nil ? CaliTheme.gold : CaliTheme.fgDim)
                    .frame(width: 32, height: 32)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 0.6))

                Text(lang.t(field.rawValue))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CaliTheme.fgStrong)

                Spacer()

                Text(formatted)
                    .font(.subheadline.weight(val != nil ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(val != nil ? CaliTheme.fgStrong : CaliTheme.fgDim)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }

    private func saveField(_ field: BodyMetricField, value: Double?) {
        store.mutate { s in
            var m = s.bodyMetrics ?? BodyMetrics()
            field.set(value, in: &m)
            m.updatedAt = CaliDate.iso(Date())
            s.bodyMetrics = m
        }
    }
}
