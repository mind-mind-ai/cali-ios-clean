import PhotosUI
import SwiftUI
import UIKit

enum MediaSubTab: String, CaseIterable {
    case photos = "📷 Kuvat"
    case muscles = "💪 Ohjelmat"
    case guide = "📋 Ohje"
}

enum PlanEditSection: String, Identifiable {
    case meals, weekly, pillars
    var id: String { rawValue }
}

struct MediaGuideView: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @ObservedObject private var navBridge = CaliNavigationBridge.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var subTab: MediaSubTab = .muscles

    private var isRegular: Bool { sizeClass == .regular }

    @State private var photoTag = "Kunto"
    @State private var photoNote = ""
    @State private var uploadStatus = ""
    @State private var isUploading = false
    @State private var showCamera = false
    @State private var selectedPickerItem: PhotosPickerItem?
    @State private var zoomImage: UIImage?
    @State private var zoomAssetName: String?

    @State private var editingPhoto: PhotoEntry?
    @State private var sharingPhoto: PhotoEntry?
    @State private var deletingPhoto: PhotoEntry?
    @State private var editingPlanSection: PlanEditSection?

    @State private var cmpLeftId: String = ""
    @State private var cmpRightId: String = ""

    private let tags = ["Kunto", "Rinta", "Selkä", "Jalka", "Skill", "Muu"]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Picker(L("Osio"), selection: $subTab) {
                    ForEach(personal.visibleMediaSubTabs, id: \.self) { t in
                        Text(
                            t == .photos ? "📷 \(lang.t("Kuvat"))" :
                            (t == .muscles ? "💪 \(lang.t("Ohjelmat"))" : "📋 \(lang.t("Ohje"))")
                        ).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)

                if subTab == .photos {
                    photosPane
                } else if subTab == .muscles {
                    MuscleAtlasView()
                } else {
                    guidePane
                }
            }
            .caliAdaptiveContainer(isRegular: isRegular)
        }
        .background(CaliTheme.bg)
        .onAppear {
            if let pending = navBridge.pendingMediaSubTab {
                subTab = pending
                navBridge.pendingMediaSubTab = nil
            } else if !personal.isMediaSubTabVisible(subTab), let first = personal.visibleMediaSubTabs.first {
                subTab = first
            }
        }
        .onChange(of: navBridge.pendingMediaSubTab) { _, pending in
            if let pending {
                subTab = pending
                navBridge.pendingMediaSubTab = nil
            }
        }
        .onChange(of: personal.prefs.hiddenMediaSubTabs) { _, _ in
            if !personal.isMediaSubTabVisible(subTab), let first = personal.visibleMediaSubTabs.first {
                subTab = first
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliSelectMusclesSubTab"))) { _ in
            subTab = .muscles
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { img in
                Task { await uploadUIImage(img) }
            }
        }
        .sheet(item: $editingPhoto) { photo in
            PhotoMetadataEditorSheet(photo: photo)
                .environmentObject(store)
        }
        .sheet(item: $sharingPhoto) { photo in
            PhotoShareStudioSheet(photo: photo)
                .environmentObject(store)
        }
        .sheet(item: $editingPlanSection) { sec in
            PlanEditorSheet(section: sec)
                .environmentObject(store)
        }
        .alert(L("Poistetaanko kuva pysyvästi?"), isPresented: Binding(
            get: { deletingPhoto != nil },
            set: { if !$0 { deletingPhoto = nil } }
        )) {
            Button(L("Poista"), role: .destructive) {
                if let target = deletingPhoto {
                    store.deletePhoto(id: target.id)
                }
                deletingPhoto = nil
            }
            Button(L("Peruuta"), role: .cancel) { deletingPhoto = nil }
        } message: {
            Text("Kuva poistetaan pysyvästi tästä laitteesta.")
        }
        .onChange(of: selectedPickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    await uploadUIImage(img)
                }
                selectedPickerItem = nil
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { zoomImage != nil || zoomAssetName != nil },
            set: { if !$0 { zoomImage = nil; zoomAssetName = nil } }
        )) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                if let ui = zoomImage {
                    Image(uiImage: ui).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity).padding()
                } else if let name = zoomAssetName {
                    Image(name).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: .infinity).padding()
                }
                Button {
                    zoomImage = nil
                    zoomAssetName = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title)
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(18)
                }
            }
            .onTapGesture { zoomImage = nil; zoomAssetName = nil }
        }
    }

    // MARK: - Photos Pane

    private var photosPane: some View {
        VStack(spacing: 12) {
            if personal.isSectionVisible(.mediaProgressPhotos) {
            VStack(alignment: .leading, spacing: 10) {
                Text(lang.t("LISÄÄ KEHITYS- TAI TREENIKUVA"))
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(CaliTheme.fgDim)
                Text(L("Kuvat pakataan automaattisesti kevyeksi ja tallennetaan paikallisesti tälle laitteelle."))
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)

                HStack(spacing: 8) {
                    Picker(L("Kategoria"), selection: $photoTag) {
                        ForEach(tags, id: \.self) { Text(lang.t($0)).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    TextField(lang.t("Kuvateksti (valinnainen…)"), text: $photoNote)
                        .font(.subheadline)
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(8)
                        .background(CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 10) {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Button {
                            showCamera = true
                        } label: {
                            Label(lang.t("Ota kuva"), systemImage: "camera")
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                        .disabled(isUploading)
                    }

                    PhotosPicker(selection: $selectedPickerItem, matching: .images) {
                        Label(lang.t("Kuvakirjasto"), systemImage: "photo.on.rectangle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(CaliTheme.border, lineWidth: 1))
                    }
                    .disabled(isUploading)
                }

                if !uploadStatus.isEmpty {
                    Text(uploadStatus).font(.caption).foregroundStyle(CaliTheme.fg)
                }
            }
            .caliGlassCard()

            if store.state.photos.count >= 2 {
                compareCard
            }

            if store.state.photos.isEmpty {
                Text(L("Ei vielä kuvia. Ota ensimmäinen kehityskuva yltä!"))
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)
                    .padding(.top, 14)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 10)], spacing: 10) {
                    ForEach(store.state.photos) { p in
                        VStack(alignment: .leading, spacing: 6) {
                            LocalPhotoView(id: p.id) { img in zoomImage = img }
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            HStack(spacing: 4) {
                                Text(p.tag)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(CaliTheme.color(for: .skill))
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(CaliTheme.color(for: .skill).opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                Spacer()
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    sharingPhoto = p
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(CaliTheme.gold)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(CaliTheme.card2)
                                        .clipShape(RoundedRectangle(cornerRadius: 5))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Jaa kuva someen")
                                Button(L("Muokkaa")) { editingPhoto = p }
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(CaliTheme.fg)
                                    .padding(.horizontal, 6).padding(.vertical, 3)
                                    .background(CaliTheme.card2)
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                Button("×") { deletingPhoto = p }
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(CaliTheme.missCircle)
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(CaliTheme.card2)
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                            Text(CaliDate.formatFi(p.date))
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                            if !p.note.isEmpty {
                                Text(p.note).font(.caption).foregroundStyle(CaliTheme.fg).lineLimit(3)
                            }
                        }
                        .padding(9)
                        .caliGlassTile(radius: 16)
                    }
                }
            }
            } else {
                Text(L("Kehityskuvat on piilotettu Oma näkymä -asetuksista."))
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fgDim)
                    .padding(.top, 14)
            }
        }
    }

    private var compareCard: some View {
        let leftPhoto = store.state.photos.first(where: { $0.id == cmpLeftId }) ?? store.state.photos.last
        let rightPhoto = store.state.photos.first(where: { $0.id == cmpRightId }) ?? store.state.photos.first

        return VStack(alignment: .leading, spacing: 8) {
            Text(lang.t("ENNEN / NYT -VERTAILU"))
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            HStack(spacing: 8) {
                Picker(L("Vasen"), selection: $cmpLeftId) {
                    ForEach(store.state.photos) { p in Text("\(CaliDate.formatFi(p.date)) · \(p.tag)").tag(p.id) }
                }.pickerStyle(.menu)
                Spacer()
                Picker(L("Oikea"), selection: $cmpRightId) {
                    ForEach(store.state.photos) { p in Text("\(CaliDate.formatFi(p.date)) · \(p.tag)").tag(p.id) }
                }.pickerStyle(.menu)
            }
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    LocalPhotoView(id: leftPhoto?.id ?? "") { zoomImage = $0 }
                        .frame(height: 210)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    if let lp = leftPhoto {
                        Text("\(CaliDate.formatFi(lp.date)) · \(lp.tag)" + (lp.note.isEmpty ? "" : " — \(lp.note)"))
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(2)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    LocalPhotoView(id: rightPhoto?.id ?? "") { zoomImage = $0 }
                        .frame(height: 210)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    if let rp = rightPhoto {
                        Text("\(CaliDate.formatFi(rp.date)) · \(rp.tag)" + (rp.note.isEmpty ? "" : " — \(rp.note)"))
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(2)
                    }
                }
            }
        }
        .caliGlassCard(strong: true, padding: 13)
        .onAppear {
            if cmpLeftId.isEmpty { cmpLeftId = store.state.photos.last?.id ?? "" }
            if cmpRightId.isEmpty { cmpRightId = store.state.photos.first?.id ?? "" }
        }
    }

    // MARK: - Guide & Nutrition Pane

    private var guidePane: some View {
        let todayKey = CaliDate.iso(Date())
        let meals = store.state.activeMeals
        let tips = store.state.activeTips
        let log = store.state.nutritionLog[todayKey] ?? [:]
        let doneMeals = meals.filter { log[$0.id] == true }.count

        return VStack(spacing: 12) {
            // Nutrition card (editable!)
            if personal.isSectionVisible(.mediaGuideMeals) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(lang.t("PÄIVÄN RAVINTO-OHJE")) · \(lang.formatDate(todayKey))")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)
                        Text(lang.t("Polttoaine kehitykselle & palautumiselle"))
                            .font(.headline)
                            .foregroundStyle(CaliTheme.fgStrong)
                        if !meals.isEmpty {
                            Text("\(doneMeals) / \(meals.count) \(lang.t("ateriaa"))")
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        Button(lang.t("Muokkaa")) { editingPlanSection = .meals }
                            .buttonStyle(CaliPillButtonStyle())
                        Image("pose-recovery")
                            .resizable().scaledToFit()
                            .frame(width: 52, height: 52)
                    }
                }

                if meals.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lang.t("Ei vielä omia aterioita. Lisää ja muokkaa oma ruokavaliosi napauttamalla alta."))
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                        Button {
                            editingPlanSection = .meals
                        } label: {
                            Label(lang.t("+ Lisää ateria"), systemImage: "plus")
                                .font(.caption.weight(.bold))
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                    }
                    .padding(.top, 2)
                } else {
                    ProgressView(value: Double(doneMeals), total: Double(max(1, meals.count)))
                        .tint(CaliTheme.doneCircle)

                    ForEach(meals) { meal in
                        let isOn = log[meal.id] == true
                        mealToggle(lang.t(meal.title), lang.t(meal.desc), isOn: isOn) { v in
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            store.mutate { s in
                                var dayLog = s.nutritionLog[todayKey] ?? [:]
                                dayLog[meal.id] = v
                                s.nutritionLog[todayKey] = dayLog
                            }
                        }
                    }
                }

                if !tips.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 6)], spacing: 6) {
                        ForEach(tips, id: \.self) { tip in
                            Text(lang.t(tip))
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fg)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 8).padding(.vertical, 5)
                                .background(CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(CaliTheme.border, lineWidth: 1))
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .caliGlassCard(strong: true)
            }

            if isRegular {
                HStack(alignment: .top, spacing: 14) {
                    if personal.isSectionVisible(.mediaGuideWeekly) { weeklySplitCard }
                    if personal.isSectionVisible(.mediaGuidePillars) { pillarsOverviewCard }
                }
            } else {
                if personal.isSectionVisible(.mediaGuideWeekly) { weeklySplitCard }
                if personal.isSectionVisible(.mediaGuidePillars) { pillarsOverviewCard }
            }
        }
    }

    private var weeklySplitCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(lang.t("VIIKKO-OHJELMA & INTENSITEETTI (MA–SU)"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    Text(lang.t("Rakenna oma viikkorytmisi"))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fg)
                }
                Spacer()
                Image("pose-workout")
                    .resizable().scaledToFit()
                    .frame(width: 52, height: 56)
                Button(lang.t("Muokkaa")) { editingPlanSection = .weekly }
                    .buttonStyle(CaliPillButtonStyle())
            }

            let filledDays = store.state.activeWeeklyPlan.filter {
                !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                !$0.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            if filledDays.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lang.t("Ei vielä viikko-ohjelmaa. Lisää päiviä ohjelmista, liikkeistä tai vapaasti omalla tekstillä."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                    Button("+ \(lang.t("Rakenna viikko-ohjelma"))") { editingPlanSection = .weekly }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
                .padding(.vertical, 6)
            } else {
                ForEach(filledDays) { day in
                    planRow(lang.weekdayCode(day.code), lang.t(day.title), lang.t(day.detail), day.intensity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .caliGlassCard()
    }

    private var pillarsOverviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(lang.t("OMAT OHJEET & PERIAATTEET"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    Text(lang.t("Omat treeniohjeet, muistiinpanot & ohjelmapoiminnat"))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fg)
                }
                Spacer()
                Button(lang.t("Muokkaa")) { editingPlanSection = .pillars }
                    .buttonStyle(CaliPillButtonStyle())
            }

            if store.state.activePillars.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(lang.t("Ei vielä omia ohjeita. Lisää vapaa ohje tai poimi liikkeistä ja ohjelmista."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                    Button("+ \(lang.t("Lisää oma ohje"))") { editingPlanSection = .pillars }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                }
                .padding(.vertical, 6)
            } else {
                ForEach(Array(store.state.activePillars.enumerated()), id: \.offset) { idx, p in
                    pillarCard(lang.t(p.head), lang.t(p.body), CaliTheme.pillarAccent(for: p.cls, index: idx))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .caliGlassCard()
    }

    private func mealToggle(_ title: String, _ desc: String, isOn: Bool, onChange: @escaping (Bool) -> Void) -> some View {
        Button {
            onChange(!isOn)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isOn ? CaliTheme.doneCircle : CaliTheme.fgDim)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(CaliTheme.fgStrong)
                    if !desc.isEmpty {
                        Text(desc).font(.caption).foregroundStyle(CaliTheme.fg)
                    }
                }
                Spacer()
            }
            .padding(9)
            .background(CaliTheme.card2)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isOn ? CaliTheme.doneCircle.opacity(0.45) : CaliTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func planRow(_ day: String, _ title: String, _ detail: String, _ level: Int) -> some View {
        let clamped = min(3, max(1, level))
        return HStack(alignment: .top, spacing: 10) {
            Text(day).font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgStrong).frame(width: 26, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(CaliTheme.fgStrong)
                if !detail.isEmpty {
                    Text(detail).font(.caption2).foregroundStyle(CaliTheme.fgDim)
                }
            }
            Spacer()
            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(i < clamped ? (clamped == 3 ? CaliTheme.gold : CaliTheme.doneCircle) : CaliTheme.borderStrong)
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.top, 4)
        }
        .padding(8)
        .background(CaliTheme.card2)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func pillarCard(_ title: String, _ body: String, _ accent: Color) -> some View {
        HStack(spacing: 10) {
            Rectangle().fill(accent).frame(width: 3).clipShape(Capsule())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgStrong)
                Text(body).font(.caption2).foregroundStyle(CaliTheme.fgDim)
            }
            Spacer()
        }
        .padding(9)
        .background(CaliTheme.card2)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func uploadUIImage(_ image: UIImage) async {
        isUploading = true
        uploadStatus = "Pakataan ja tallennetaan kuvaa…"
        defer { isUploading = false }

        let resized = resizeImage(image, maxEdge: 1080)
        guard let jpeg = resized.jpegData(compressionQuality: 0.80) else {
            uploadStatus = "Kuvan pakkaus epäonnistui."
            return
        }
        let ok = store.savePhoto(jpegData: jpeg, tag: photoTag, note: String(photoNote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)))
        if ok {
            photoNote = ""
            uploadStatus = "Kuva tallennettu ✓ (\(jpeg.count / 1024) KB)"
        } else {
            uploadStatus = "Kuvan tallennus epäonnistui."
        }
    }

    private func resizeImage(_ img: UIImage, maxEdge: CGFloat) -> UIImage {
        let maxDim = max(img.size.width, img.size.height)
        guard maxDim > maxEdge else { return img }
        let scale = maxEdge / maxDim
        let newSize = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in img.draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}

// MARK: - Photo Metadata Editor Sheet

struct PhotoMetadataEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    let photo: PhotoEntry

    @State private var date: Date = Date()
    @State private var tag: String = "Kunto"
    @State private var note: String = ""

    private let tags = ["Kunto", "Rinta", "Selkä", "Jalka", "Skill", "Muu"]

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Tiedot")) {
                    DatePicker("Päivämäärä", selection: $date, displayedComponents: .date)
                    Picker(L("Kategoria"), selection: $tag) {
                        ForEach(tags, id: \.self) { Text($0).tag($0) }
                    }
                }
                Section("Kuvateksti") {
                    TextEditor(text: $note).frame(minHeight: 90)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle(L("Muokkaa kuvan tietoja"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Tallenna")) {
                        store.mutate { s in
                            if let idx = s.photos.firstIndex(where: { $0.id == photo.id }) {
                                s.photos[idx].date = CaliDate.iso(date)
                                s.photos[idx].tag = String(tag.prefix(24))
                                s.photos[idx].note = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300))
                            }
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                date = CaliDate.parse(photo.date) ?? Date()
                tag = tags.contains(photo.tag) ? photo.tag : "Kunto"
                note = photo.note
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Plan / Meals / Weekly / Pillars Editor Sheet

struct PlanEditorSheet: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss
    let section: PlanEditSection

    @State private var draftMeals: [MealPlanItem] = []
    @State private var draftTipsText: String = ""
    @State private var draftWeekly: [WeeklyPlanDay] = []
    @State private var draftPillars: [PillarItem] = []

    private var sheetTitle: String {
        switch section {
        case .meals: lang.t("Muokkaa ravinto-ohjetta")
        case .weekly: lang.t("Muokkaa viikko-ohjelmaa")
        case .pillars: lang.t("OMAT OHJEET & PERIAATTEET")
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch section {
                    case .meals:
                        mealsEditor
                    case .weekly:
                        weeklyEditor
                    case .pillars:
                        pillarsEditor
                    }

                    Button(L("Palauta oletus")) {
                        resetSection()
                        dismiss()
                    }
                    .buttonStyle(CaliPillButtonStyle())
                    .padding(.top, 4)
                }
                .padding(14)
            }
            .background(CaliTheme.bg)
            .navigationTitle(sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Peruuta")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Tallenna")) { saveSection(); dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { loadDraft() }
        }
        .preferredColorScheme(.dark)
    }

    private var mealsEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("ATERIAT")).font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                Spacer()
                Button(L("+ Lisää ateria")) {
                    guard draftMeals.count < 10 else { return }
                    draftMeals.append(MealPlanItem(id: "meal-\(Int(Date().timeIntervalSince1970))", title: "🥗 Välipala", desc: ""))
                }
                .buttonStyle(CaliPillButtonStyle(primary: true))
            }

            ForEach($draftMeals) { $meal in
                VStack(spacing: 6) {
                    HStack {
                        TextField(L("Ateria"), text: $meal.title)
                            .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                        Button("×") {
                            guard let cur = draftMeals.firstIndex(where: { $0.id == meal.id }) else { return }
                            draftMeals.remove(at: cur)
                        }
                        .buttonStyle(CaliPillButtonStyle())
                    }
                    TextField(L("Sisältö / ohje"), text: $meal.desc)
                        .font(.caption)
                        .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .padding(10)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }

            Text(L("RAVINTOVINKIT (YKSI PER RIVI)"))
                .font(.caption.weight(.bold)).foregroundStyle(CaliTheme.fgDim)
                .padding(.top, 4)
            TextEditor(text: $draftTipsText)
                .frame(minHeight: 100)
                .padding(6)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 9))
        }
    }

    private var weeklyEditor: some View {
        VStack(spacing: 10) {
            ForEach(Array(draftWeekly.enumerated()), id: \.offset) { idx, _ in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(lang.weekdayCode(draftWeekly[idx].code))
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(CaliTheme.gold)
                            .frame(width: 28, alignment: .leading)
                        TextField(lang.t("Päivän teema tai oma treeni"), text: $draftWeekly[idx].title)
                            .font(.subheadline)
                            .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                        Picker("Int.", selection: $draftWeekly[idx].intensity) {
                            Text("1").tag(1)
                            Text("2").tag(2)
                            Text("3").tag(3)
                        }
                        .pickerStyle(.menu)
                        if !draftWeekly[idx].title.isEmpty || !draftWeekly[idx].detail.isEmpty {
                            Button {
                                draftWeekly[idx].title = ""
                                draftWeekly[idx].detail = ""
                                draftWeekly[idx].intensity = 1
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    TextField(lang.t("Liikkeet, sarjat tai oma ohje…"), text: $draftWeekly[idx].detail, axis: .vertical)
                        .lineLimit(2...5)
                        .font(.caption)
                        .padding(7).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                    HStack(spacing: 8) {
                        Menu {
                            ForEach(store.state.activeWorkoutPrograms) { prog in
                                Button(lang.t(prog.title)) {
                                    if draftWeekly[idx].title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftWeekly[idx].title = lang.t(prog.title)
                                    }
                                    let exList = prog.exercises.prefix(6).map { lang.t($0.name) }.joined(separator: ", ")
                                    if draftWeekly[idx].detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftWeekly[idx].detail = exList
                                    } else {
                                        draftWeekly[idx].detail += "\n" + exList
                                    }
                                }
                            }
                        } label: {
                            Label(lang.t("Ohjelma"), systemImage: "plus.circle")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(CaliTheme.todayBlue)
                        }

                        Menu {
                            ForEach(AtlasCatalog.exercises.prefix(40)) { ex in
                                Button(ex.localizedName(lang.current)) {
                                    let name = ex.localizedName(lang.current)
                                    if draftWeekly[idx].detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftWeekly[idx].detail = name
                                    } else {
                                        draftWeekly[idx].detail += ", " + name
                                    }
                                }
                            }
                        } label: {
                            Label(lang.t("Liike"), systemImage: "plus.circle")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(CaliTheme.gold)
                        }
                        Spacer()
                    }
                }
                .padding(10)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }
        }
    }

    private var pillarsEditor: some View {
        VStack(spacing: 10) {
            ForEach(Array(draftPillars.enumerated()), id: \.offset) { idx, _ in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        TextField(lang.t("Otsikko"), text: $draftPillars[idx].head)
                            .font(.subheadline.weight(.semibold))
                            .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))
                        Button(role: .destructive) {
                            draftPillars.remove(at: idx)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundStyle(CaliTheme.missCircle)
                        }
                        .buttonStyle(.plain)
                    }
                    TextField(lang.t("Kuvaus tai oma ohje…"), text: $draftPillars[idx].body, axis: .vertical)
                        .lineLimit(3...6)
                        .font(.caption)
                        .padding(8).background(CaliTheme.card).clipShape(RoundedRectangle(cornerRadius: 7))

                    HStack(spacing: 8) {
                        Menu {
                            ForEach(store.state.activeWorkoutPrograms) { prog in
                                Button(lang.t(prog.title)) {
                                    if draftPillars[idx].head.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftPillars[idx].head = lang.t(prog.title)
                                    }
                                    let exList = prog.exercises.map { "\(lang.t($0.name)) (\($0.sets)×\($0.target))" }.joined(separator: "\n")
                                    if draftPillars[idx].body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftPillars[idx].body = exList
                                    } else {
                                        draftPillars[idx].body += "\n" + exList
                                    }
                                }
                            }
                        } label: {
                            Label(lang.t("Ohjelma"), systemImage: "plus.circle")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(CaliTheme.todayBlue)
                        }

                        Menu {
                            ForEach(AtlasCatalog.exercises.prefix(40)) { ex in
                                Button(ex.localizedName(lang.current)) {
                                    let name = ex.localizedName(lang.current)
                                    if draftPillars[idx].body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        draftPillars[idx].body = name
                                    } else {
                                        draftPillars[idx].body += ", " + name
                                    }
                                }
                            }
                        } label: {
                            Label(lang.t("Liike"), systemImage: "plus.circle")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(CaliTheme.gold)
                        }
                        Spacer()
                    }
                }
                .padding(10)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            }

            Button {
                let classes = ["p-str", "p-con", "p-rec"]
                draftPillars.append(PillarItem(cls: classes[draftPillars.count % 3], head: "", body: ""))
            } label: {
                Label(lang.t("Lisää oma ohje"), systemImage: "plus")
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(CaliPillButtonStyle(primary: true))
        }
    }

    private func loadDraft() {
        switch section {
        case .meals:
            draftMeals = store.state.activeMeals
            draftTipsText = store.state.activeTips.joined(separator: "\n")
        case .weekly:
            draftWeekly = store.state.activeWeeklyPlan
        case .pillars:
            draftPillars = store.state.activePillars
        }
    }

    private func saveSection() {
        store.mutate { s in
            var plan = s.customPlan ?? CustomPlan()
            switch section {
            case .meals:
                let cleanMeals = draftMeals.compactMap { m -> MealPlanItem? in
                    let t = m.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    let d = m.desc.trimmingCharacters(in: .whitespacesAndNewlines)
                    if t.isEmpty && d.isEmpty { return nil }
                    return MealPlanItem(id: m.id, title: String((t.isEmpty ? "Ateria" : t).prefix(40)), desc: String(d.prefix(220)))
                }
                plan.meals = Array(cleanMeals.prefix(10))
                let tips = draftTipsText
                    .split(separator: "\n")
                    .map { String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100)) }
                    .filter { !$0.isEmpty }
                plan.tips = Array(tips.prefix(12))
            case .weekly:
                let codes = ["MA", "TI", "KE", "TO", "PE", "LA", "SU"]
                plan.weekly = draftWeekly.enumerated().map { idx, d in
                    let code = idx < codes.count ? codes[idx] : d.code
                    return WeeklyPlanDay(
                        code: code,
                        title: String(d.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)),
                        detail: String(d.detail.trimmingCharacters(in: .whitespacesAndNewlines).prefix(400)),
                        intensity: min(3, max(1, d.intensity))
                    )
                }
            case .pillars:
                let classes = ["p-str", "p-con", "p-rec"]
                let cleaned = draftPillars.enumerated().compactMap { idx, p -> PillarItem? in
                    let head = p.head.trimmingCharacters(in: .whitespacesAndNewlines)
                    let body = p.body.trimmingCharacters(in: .whitespacesAndNewlines)
                    if head.isEmpty && body.isEmpty { return nil }
                    return PillarItem(
                        cls: classes[idx % 3],
                        head: String(head.prefix(80)),
                        body: String(body.prefix(800))
                    )
                }
                plan.pillars = Array(cleaned.prefix(20))
            }
            s.customPlan = plan
        }
    }

    private func resetSection() {
        store.mutate { s in
            guard var plan = s.customPlan else { return }
            switch section {
            case .meals:
                plan.meals = nil
                plan.tips = nil
            case .weekly:
                plan.weekly = nil
            case .pillars:
                plan.pillars = nil
            }
            s.customPlan = plan.isEmpty ? nil : plan
        }
    }
}

struct LocalPhotoView: View {
    @EnvironmentObject var store: CaliStore
    let id: String
    var onTap: (UIImage) -> Void
    @State private var image: UIImage?
    @State private var didLoad = false

    var body: some View {
        Group {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .onTapGesture { onTap(img) }
            } else if didLoad {
                ZStack {
                    CaliTheme.card2
                    Image(systemName: "photo")
                        .font(.title3)
                        .foregroundStyle(CaliTheme.fgDim)
                }
            } else {
                ZStack {
                    CaliTheme.card2
                    ProgressView().tint(CaliTheme.fgDim)
                }
            }
        }
        .task(id: id) {
            didLoad = false
            guard !id.isEmpty else {
                didLoad = true
                return
            }
            image = store.loadPhotoImage(id: id)
            didLoad = true
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraPicker
        init(parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImage(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
