import SwiftUI
import UIKit

struct SkillsView: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var filter: String = "all"
    @State private var showCreateSheet = false
    @State private var editingSkill: Skill?
    @State private var showHiddenSkills = false

    private var isRegular: Bool { sizeClass == .regular }

    private let filters: [(String, String)] = [
        ("all", "Kaikki"), ("push", "Push"), ("pull", "Pull"), ("leg", "Leg"), ("skill", "Core / Skill")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("CALISTHENICS SKILL TREE"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)
                        Text(lang.t("Askel askeleelta kohti vaativimpia liikkeitä"))
                            .font(.headline)
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text(lang.t("Kiinnitä aktiivinen tavoite etusivulle ja kuittaa portaat sitä mukaa kun tekniikka ja toistot täyttyvät."))
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                    Image("pose-skills")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 92, height: 92)
                }
                .caliGlassCard(strong: true)

                HStack {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(filters, id: \.0) { item in
                                Button(item.0 == "all" ? lang.t("Kaikki") : item.1) { filter = item.0 }
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(filter == item.0 ? CaliTheme.fgStrong : CaliTheme.fgDim)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(filter == item.0 ? CaliTheme.card2 : CaliTheme.card)
                                    .clipShape(Capsule(style: .continuous))
                                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: filter == item.0 ? CaliTheme.todayBlue : nil, strong: filter == item.0), lineWidth: 1))
                            }
                        }
                    }
                    Button(lang.t("+ Oma")) { showCreateSheet = true }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }

                if filteredSkills.isEmpty {
                    Text(L("Ei taitotavoitteita tässä kategoriassa. Lisää oma tavoite yltä!"))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                        .padding(.top, 16)
                } else if isRegular {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)], spacing: 14) {
                        ForEach(filteredSkills) { skill in
                            skillCard(skill)
                        }
                    }
                } else {
                    ForEach(filteredSkills) { skill in
                        skillCard(skill)
                    }
                }

                if !personal.prefs.hiddenSkillIds.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { showHiddenSkills.toggle() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "eye.slash")
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.fgDim)
                                Text("Piilotetut taidot (\(personal.prefs.hiddenSkillIds.count))")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CaliTheme.fgDim)
                                Spacer()
                                Image(systemName: showHiddenSkills ? "chevron.up" : "chevron.down")
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                        }
                        .buttonStyle(.plain)

                        if showHiddenSkills {
                            ForEach(personal.prefs.hiddenSkillIds, id: \.self) { skId in
                                let label = store.state.skills.first(where: { $0.id == skId })?.name ?? skId
                                HStack {
                                    Text(label).font(.caption).foregroundStyle(CaliTheme.fg)
                                    Spacer()
                                    Button(L("Näytä")) {
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        personal.unhideSkill(skId)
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
            }
            .caliAdaptiveContainer(isRegular: isRegular)
        }
        .background(CaliTheme.bg)
        .sheet(isPresented: $showCreateSheet) {
            SkillEditorSheet(existingSkill: nil).environmentObject(store)
        }
        .sheet(item: $editingSkill) { skill in
            SkillEditorSheet(existingSkill: skill).environmentObject(store)
        }
    }

    private var filteredSkills: [Skill] {
        let activeId = store.state.settings.activeSkillId
        return store.state.skills
            .filter { !personal.isSkillHidden($0.id) && (filter == "all" || $0.category == filter) }
            .sorted { a, b in
                if a.id == activeId && b.id != activeId { return true }
                if b.id == activeId && a.id != activeId { return false }
                return false
            }
    }

    private func skillCard(_ skill: Skill) -> some View {
        let doneCount = skill.steps.filter(\.done).count
        let total = max(1, skill.steps.count)
        let pct = skill.steps.isEmpty ? 0 : Int(round(Double(doneCount) / Double(total) * 100))
        let curIdx = skill.steps.firstIndex(where: { !$0.done })
        let isPinned = store.state.settings.activeSkillId == skill.id
        let catCol = CaliTheme.color(forCategory: skill.category)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(lang.t(skill.name)).font(.headline).foregroundStyle(CaliTheme.fgStrong)
                    if !skill.summary.isEmpty {
                        Text(lang.t(skill.summary)).font(.caption).foregroundStyle(CaliTheme.fgDim)
                    }
                }
                Spacer()
                Text(lang.categoryLabel(skill.category))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(catCol)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(catCol.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            }

            HStack(spacing: 6) {
                Text("\(lang.t("Edistyminen")): \(doneCount) / \(skill.steps.count) (\(pct) %)")
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)
                Spacer()
                Button(L("Muokkaa")) {
                    editingSkill = skill
                }
                .buttonStyle(CaliPillButtonStyle())

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { personal.hideSkill(skill.id) }
                } label: {
                    Image(systemName: "eye.slash")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(CaliPillButtonStyle())
                .accessibilityLabel(lang.t("Piilota taito"))

                Button(isPinned ? "🎯 \(lang.t("Etusivulla"))" : lang.t("Kiinnitä")) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    store.mutate { $0.settings.activeSkillId = skill.id }
                }
                .buttonStyle(CaliPillButtonStyle(primary: isPinned))
            }

            ProgressView(value: Double(doneCount), total: Double(total))
                .tint(CaliTheme.doneCircle)

            VStack(spacing: 7) {
                ForEach(Array(skill.steps.enumerated()), id: \.offset) { idx, step in
                    SkillStepRow(
                        skillId: skill.id,
                        index: idx,
                        step: step,
                        isCurrent: idx == curIdx
                    )
                }
            }
        }
        .caliGlassCard(accent: isPinned ? CaliTheme.todayBlue : nil, strong: isPinned)
    }
}

private struct SkillStepRow: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    let skillId: String
    let index: Int
    let step: SkillStep
    let isCurrent: Bool

    @State private var bestDraft: String = ""
    @FocusState private var bestFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(index + 1). \(lang.t(step.title))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                Spacer()
                if !step.target.isEmpty {
                    Text(lang.t(step.target))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(CaliTheme.fgDim)
                }
            }

            if !step.tip.isEmpty {
                Text(lang.t(step.tip)).font(.caption).foregroundStyle(CaliTheme.fgDim)
            }

            if step.done && !step.doneAt.isEmpty {
                Text("\(lang.t("Saavutettu")) \(lang.formatDate(step.doneAt))" + (step.best.isEmpty ? "" : " · \(step.best)"))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.doneCircle)
            }

            HStack(spacing: 8) {
                TextField(lang.t("Oma paras (esim. 3×6)"), text: $bestDraft)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(.horizontal, 8).padding(.vertical, 6)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(CaliTheme.border, lineWidth: 1))
                    .focused($bestFocused)
                    .onSubmit { commitBest() }
                    .onChange(of: bestFocused) { _, focused in
                        if !focused { commitBest() }
                    }

                Button(step.done ? lang.t("Suoritettu ✓") : lang.t("Merkitse tehdyksi")) {
                    commitBest()
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    store.mutate { s in
                        if let si = s.skills.firstIndex(where: { $0.id == skillId }),
                           index < s.skills[si].steps.count {
                            s.skills[si].steps[index].done.toggle()
                            s.skills[si].steps[index].doneAt = s.skills[si].steps[index].done ? CaliDate.iso(Date()) : ""
                        }
                    }
                }
                .buttonStyle(CaliPillButtonStyle(primary: !step.done))
            }
        }
        .padding(10)
        .caliGlassTile(radius: 13, accent: isCurrent ? CaliTheme.todayBlue : (step.done ? CaliTheme.doneCircle : nil))
        .opacity(step.done ? 0.78 : 1)
        .onAppear { bestDraft = step.best }
        .onChange(of: step.best) { _, newVal in
            if !bestFocused { bestDraft = newVal }
        }
    }

    private func commitBest() {
        let trimmed = String(bestDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        guard trimmed != step.best else { return }
        store.mutate { s in
            if let si = s.skills.firstIndex(where: { $0.id == skillId }),
               index < s.skills[si].steps.count {
                s.skills[si].steps[index].best = trimmed
            }
        }
    }
}

// MARK: - Structured Skill Editor (Create / Edit / Reorder Steps / Delete)

private struct DraftSkillStep: Identifiable {
    let id = UUID()
    var title: String
    var target: String
    var tip: String
    var done: Bool
    var best: String
    var doneAt: String
}

struct SkillEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    let existingSkill: Skill?

    @State private var name = ""
    @State private var category = "skill"
    @State private var summary = ""
    @State private var steps: [DraftSkillStep] = []
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L("TAITOTAVOITE"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        TextField("Liikkeen nimi (esim. Dragon Flag)", text: $name)
                            .padding(10).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))

                        Picker(L("Kategoria"), selection: $category) {
                            Text("Push").tag("push")
                            Text("Pull").tag("pull")
                            Text("Leg").tag("leg")
                            Text("Core / Skill").tag("skill")
                        }
                        .pickerStyle(.segmented)

                        TextField("Lyhyt kuvaus (mitä liike kehittää?)", text: $summary)
                            .padding(10).background(CaliTheme.card2).clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .padding(12)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(CaliTheme.border, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(L("PORTAAT (JÄRJESTYS, TAVOITE & VINKKI)"))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Menu {
                                ForEach(AtlasCatalog.exercises) { ex in
                                    Button(ex.name) {
                                        addExerciseAsStep(ex)
                                    }
                                }
                            } label: {
                                Label("Valitse liike", systemImage: "list.bullet")
                            }
                            .buttonStyle(CaliPillButtonStyle())
                            Button(L("+ Lisää porras")) {
                                guard steps.count < 20 else { return }
                                steps.append(DraftSkillStep(title: "", target: "3 × 8", tip: "", done: false, best: "", doneAt: ""))
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                        }

                        ForEach($steps) { $step in
                            let idx = steps.firstIndex(where: { $0.id == step.id }) ?? 0
                            VStack(spacing: 6) {
                                HStack(spacing: 6) {
                                    Text("\(idx + 1).")
                                        .font(.caption.weight(.bold).monospacedDigit())
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .frame(width: 20, alignment: .leading)

                                    TextField("Porras (esim. Tuck Hold)", text: $step.title)
                                        .font(.subheadline)
                                        .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                                    TextField(L("Tavoite"), text: $step.target)
                                        .font(.caption)
                                        .frame(width: 82)
                                        .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                                }

                                HStack(spacing: 6) {
                                    TextField("Tekniikkavinkki (valinnainen)", text: $step.tip)
                                        .font(.caption)
                                        .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                                    Button {
                                        guard let cur = steps.firstIndex(where: { $0.id == step.id }), cur > 0 else { return }
                                        steps.swapAt(cur - 1, cur)
                                    } label: { Image(systemName: "arrow.up") }
                                        .buttonStyle(CaliPillButtonStyle())
                                        .disabled(idx == 0)

                                    Button {
                                        guard let cur = steps.firstIndex(where: { $0.id == step.id }), cur < steps.count - 1 else { return }
                                        steps.swapAt(cur, cur + 1)
                                    } label: { Image(systemName: "arrow.down") }
                                        .buttonStyle(CaliPillButtonStyle())
                                        .disabled(idx >= steps.count - 1)

                                    Button {
                                        guard steps.count > 1,
                                              let cur = steps.firstIndex(where: { $0.id == step.id }) else { return }
                                        steps.remove(at: cur)
                                    } label: { Image(systemName: "xmark") }
                                        .buttonStyle(CaliPillButtonStyle())
                                        .disabled(steps.count <= 1)
                                }
                            }
                            .padding(9)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(CaliTheme.border, lineWidth: 1))
                        }
                    }
                    .padding(12)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(CaliTheme.border, lineWidth: 1))

                    if existingSkill != nil {
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Text(L("Poista tavoite"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(14)
            }
            .background(CaliTheme.bg)
            .navigationTitle(existingSkill == nil ? "Uusi taitotavoite" : "Muokkaa taitotavoitetta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existingSkill == nil ? "Luo" : "Tallenna") { saveSkill() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Poistetaanko taitotavoite?", isPresented: $confirmDelete) {
                Button(L("Poista"), role: .destructive) { deleteSkill() }
                Button(L("Peruuta"), role: .cancel) {}
            } message: {
                Text("Tavoite ja kaikki sen portaat poistetaan pysyvästi.")
            }
            .onAppear { loadDraft() }
        }
        .preferredColorScheme(.dark)
    }

    private func loadDraft() {
        if let sk = existingSkill {
            name = sk.name
            category = sk.category
            summary = sk.summary
            steps = sk.steps.map {
                DraftSkillStep(title: $0.title, target: $0.target, tip: $0.tip, done: $0.done, best: $0.best, doneAt: $0.doneAt)
            }
        }
        if steps.isEmpty {
            steps = [DraftSkillStep(title: "", target: "3 × 8", tip: "", done: false, best: "", doneAt: "")]
        }
    }

    private func addExerciseAsStep(_ ex: AtlasExercise) {
        guard steps.count < 20 else { return }
        let firstCue = ex.steps.first ?? ""
        if steps.count == 1 && steps[0].title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            steps[0].title = ex.name
            steps[0].tip = firstCue
        } else {
            steps.append(DraftSkillStep(title: ex.name, target: "3 × 8", tip: firstCue, done: false, best: "", doneAt: ""))
        }
    }

    private func saveSkill() {
        let cleanName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        guard !cleanName.isEmpty else { return }
        let cleanSummary = String(summary.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180))
        let mapped: [SkillStep] = steps
            .filter { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .prefix(20)
            .map {
                SkillStep(
                    title: String($0.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)),
                    target: String($0.target.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40)),
                    tip: String($0.tip.trimmingCharacters(in: .whitespacesAndNewlines).prefix(220)),
                    done: $0.done,
                    best: String($0.best.prefix(48)),
                    doneAt: $0.doneAt
                )
            }
        let finalSteps = mapped.isEmpty
            ? [SkillStep(title: "\(cleanName) — perusharjoitus", target: "3 × 8", tip: "Hallittu tekniikka")]
            : mapped

        if let existing = existingSkill {
            store.mutate { s in
                if let idx = s.skills.firstIndex(where: { $0.id == existing.id }) {
                    s.skills[idx].name = cleanName
                    s.skills[idx].category = category
                    s.skills[idx].summary = cleanSummary
                    s.skills[idx].steps = finalSteps
                }
            }
        } else {
            let id = "sk-\(Int(Date().timeIntervalSince1970))"
            store.mutate { s in
                s.skills.append(Skill(id: id, name: cleanName, category: category, summary: cleanSummary, steps: finalSteps))
                s.settings.activeSkillId = id
            }
        }
        dismiss()
    }

    private func deleteSkill() {
        guard let existing = existingSkill else { return }
        store.mutate { s in
            s.skills.removeAll { $0.id == existing.id }
            if s.settings.activeSkillId == existing.id {
                s.settings.activeSkillId = s.skills.first?.id ?? ""
            }
        }
        dismiss()
    }
}
