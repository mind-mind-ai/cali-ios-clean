import SwiftUI

// MARK: - Anatomical Muscle Zones (Original CALI OLED Geometric Style)

enum MuscleZone: String, CaseIterable, Identifiable, Hashable {
    // Front
    case deltoid = "Olkapäät"
    case chest = "Rinta"
    case biceps = "Hauis"
    case forearms = "Kyynärvarret"
    case abs = "Vatsalihakset"
    case obliques = "Vino vatsa"
    case quads = "Etureidet"
    case adductors = "Lähentäjät"
    case tibialis = "Sääret"
    // Back
    case traps = "Epäkkäät"
    case lats = "Leveä selkä"
    case triceps = "Ojentajat"
    case lowerBack = "Alaselkä"
    case glutes = "Pakarat"
    case hamstrings = "Takareidet"
    case calves = "Pohkeet"

    var id: String { rawValue }

    var isFront: Bool {
        switch self {
        case .deltoid, .chest, .biceps, .forearms, .abs, .obliques, .quads, .adductors, .tibialis:
            return true
        default:
            return false
        }
    }

    var latinName: String {
        switch self {
        case .deltoid: "Deltoideus"
        case .chest: "Pectoralis Major"
        case .biceps: "Biceps Brachii"
        case .forearms: "Brachioradialis"
        case .abs: "Rectus Abdominis"
        case .obliques: "Obliquus Externus"
        case .quads: "Quadriceps Femoris"
        case .adductors: "Adductores"
        case .tibialis: "Tibialis Anterior"
        case .traps: "Trapezius"
        case .lats: "Latissimus Dorsi"
        case .triceps: "Triceps Brachii"
        case .lowerBack: "Erector Spinae"
        case .glutes: "Gluteus Maximus"
        case .hamstrings: "Ischiocrurales"
        case .calves: "Gastrocnemius"
        }
    }

    var group: MuscleGroup {
        switch self {
        case .abs, .obliques: .core
        case .biceps, .triceps, .forearms: .arms
        case .traps, .lats, .lowerBack: .back
        case .chest: .chest
        case .deltoid: .shoulders
        case .quads, .adductors, .glutes, .hamstrings, .calves, .tibialis: .legs
        }
    }

    static var frontZones: [MuscleZone] { allCases.filter(\.isFront) }
    static var backZones: [MuscleZone] { allCases.filter { !$0.isFront } }
}

enum MuscleGroup: String, CaseIterable, Identifiable {
    case all = "Kaikki"
    case core = "Vatsa"
    case arms = "Kädet"
    case back = "Selkä"
    case chest = "Rinta"
    case shoulders = "Olkapäät"
    case legs = "Jalat"
    case conditioning = "Kunto"
    case mobility = "Venyttely"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .all: "figure.strengthtraining.traditional"
        case .core: "circle.grid.2x2.fill"
        case .arms: "figure.boxing"
        case .back: "figure.rowing"
        case .chest: "figure.core.training"
        case .shoulders: "figure.arms.open"
        case .legs: "figure.run"
        case .conditioning: "flame.fill"
        case .mobility: "figure.flexibility"
        }
    }
}

enum WorkoutPackageKind: String, CaseIterable, Identifiable {
    case outdoor = "Ulko"
    case home = "Koti"
    case gym = "Sali"
    case routine = "Rutiinit"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .outdoor: "Puistotangot, dipit & kehonpaino ulkona"
        case .home: "Lattia, seinä & renkaat kotona"
        case .gym: "Lisäpainot, taljat & käsipainot"
        case .routine: "Nopeat 10–20 min lisärutiinit treeniin"
        }
    }

    var icon: String {
        switch self {
        case .outdoor: "sun.max.fill"
        case .home: "house.fill"
        case .gym: "dumbbell.fill"
        case .routine: "bolt.fill"
        }
    }

    var accent: Color {
        switch self {
        case .outdoor: CaliTheme.doneCircle
        case .home: CaliTheme.gold
        case .gym: CaliTheme.todayBlue
        case .routine: CaliTheme.fgStrong
        }
    }
}

struct AtlasExercise: Identifiable, Hashable {
    let id: String
    let name: String
    let group: MuscleGroup
    let primary: [MuscleZone]
    let secondary: [MuscleZone]
    let packages: [WorkoutPackageKind]
    let level: String
    let summary: String
    let steps: [String]
    let tip: String
    let icon: String
}

enum AtlasCatalog {
    static let exercises: [AtlasExercise] = [
        AtlasExercise(
            id: "pullup",
            name: "Leuanveto (Myötäote)",
            group: .back,
            primary: [.lats],
            secondary: [.biceps, .forearms, .traps],
            packages: [.outdoor, .gym],
            level: "Perus",
            summary: "Ylävartalon vetoliike leveälle selkälihakselle ja puristusvoimalle.",
            steps: [
                "Tartu tankoon hieman hartioita leveämmällä myötäotteella.",
                "Aktivoi lavat alas ennen vetoa ja vedä rinta kohti tankoa.",
                "Laskeudu hallitusti täyteen roikuntaan (2–3 s)."
            ],
            tip: "Pidä kyynärpäät hieman edessä ja vältä heijaamista.",
            icon: "figure.climbing"
        ),
        AtlasExercise(
            id: "dip",
            name: "Nojapuudippi",
            group: .chest,
            primary: [.chest, .triceps],
            secondary: [.deltoid],
            packages: [.outdoor, .gym],
            level: "Perus",
            summary: "Tehokas työntöliike rinnalle, ojentajille ja etuolkapäille.",
            steps: [
                "Nouse suorille käsille, lavat alhaalla ja rinta auki.",
                "Nojaa kevyesti eteenpäin ja laskeudu kunnes olkapää on kyynärpään tasolla.",
                "Työnnä räjähtävästi ylös lukitsematta hartioita korviin."
            ],
            tip: "Kevyt etunoja korostaa rintaa, pystympi asento ojentajia.",
            icon: "figure.core.training"
        ),
        AtlasExercise(
            id: "pike-pushup",
            name: "Pike-punnerrus (HSPU-pohja)",
            group: .shoulders,
            primary: [.deltoid],
            secondary: [.triceps, .traps],
            packages: [.outdoor, .home],
            level: "Keskitaso",
            summary: "Pystysuora työntöliike olkapäille ja käsilläseisontapunnerrukseen.",
            steps: [
                "Asetu V-asentoon, kädet hartioiden leveydellä.",
                "Laske pää käsien etupuolelle kolmiolinjassa.",
                "Työnnä takaisin ylös ja avaa olkapäät täyteen linjaan."
            ],
            tip: "Nosta jalat korokkeelle kun perusversio kevenee.",
            icon: "figure.arms.open"
        ),
        AtlasExercise(
            id: "pushup",
            name: "Rintapunnerrus",
            group: .chest,
            primary: [.chest],
            secondary: [.triceps, .deltoid, .abs],
            packages: [.outdoor, .home, .routine],
            level: "Perus",
            summary: "Klassinen työntöliike koko ylävartalolle ja keskivartalolle.",
            steps: [
                "Kädet hartioiden leveydellä, vartalo suorassa lankussa.",
                "Laske rinta hallitusti lähes lattiaan kyynärpäät ~45° kulmassa.",
                "Työnnä ylös ja pyöristä yläselkää kevyesti lopussa."
            ],
            tip: "Pidä pakarat ja vatsa tiukkana koko sarjan ajan.",
            icon: "figure.strengthtraining.functional"
        ),
        AtlasExercise(
            id: "hammer-curl",
            name: "Vuorottainen Hammer Curl",
            group: .arms,
            primary: [.biceps],
            secondary: [.forearms],
            packages: [.gym, .home],
            level: "Perus",
            summary: "Neutraaliote kohdistuu hauikseen ja kyynärvarren brachioradialikseen.",
            steps: [
                "Seiso hartioiden levyisessä asennossa, kämmenet toisiaan kohti.",
                "Pidä kyynärpäät kyljissä ja nosta toinen käsipaino hallitusti ylös.",
                "Laske rauhallisesti alas ja toista toisella kädellä."
            ],
            tip: "Älä kierrä rannetta noston aikana.",
            icon: "dumbbell.fill"
        ),
        AtlasExercise(
            id: "ring-row",
            name: "Rengassoutu",
            group: .back,
            primary: [.lats, .traps],
            secondary: [.biceps, .forearms],
            packages: [.outdoor, .home],
            level: "Perus",
            summary: "Vaakasuora vetoliike ryhdille, yläselälle ja lapatuen hallintaan.",
            steps: [
                "Asetu vinokulmaan renkaiden alle, vartalo suorana.",
                "Vedä renkaat rinnan sivuille ja purista lapoja yhteen.",
                "Laskeudu hitaasti takaisin suorille käsille."
            ],
            tip: "Mitä vaakasuorempi kulma, sitä raskaampi liike.",
            icon: "figure.rowing"
        ),
        AtlasExercise(
            id: "lsit",
            name: "L-Sit (Lattia / Nojapuut)",
            group: .core,
            primary: [.abs],
            secondary: [.quads, .triceps, .obliques],
            packages: [.outdoor, .home, .routine],
            level: "Keskitaso",
            summary: "Isometrinen keskivartalo- ja lonkankoukistajaliike.",
            steps: [
                "Paina kädet vahvasti alustaan ja työnnä hartiat alas.",
                "Nosta suorat jalat (tai polvet koukussa) vaakatasoon.",
                "Hengitä rauhallisesti ja pidä asento 10–25 s."
            ],
            tip: "Aloita yhdellä suoralla jalalla (Tuck / One-leg L-sit).",
            icon: "circle.grid.2x2.fill"
        ),
        AtlasExercise(
            id: "hanging-leg-raise",
            name: "Roikkuva jalannosto",
            group: .core,
            primary: [.abs, .obliques],
            secondary: [.forearms, .lats],
            packages: [.outdoor, .gym],
            level: "Keskitaso",
            summary: "Vahvistaa koko vatsalihasketjua ja puristusvoimaa.",
            steps: [
                "Roiku tangossa hartiat aktiivisina.",
                "Nosta jalat hallitusti vaakaan tai tankoon asti.",
                "Laske alas ilman heilahdusta."
            ],
            tip: "Käännä lantiota hieman ylös yläasennossa.",
            icon: "figure.core.training"
        ),
        AtlasExercise(
            id: "pistol-squat",
            name: "Pistoolikyykky (Yhden jalan)",
            group: .legs,
            primary: [.quads, .glutes],
            secondary: [.hamstrings, .calves, .adductors],
            packages: [.outdoor, .home],
            level: "Edistynyt",
            summary: "Voimaa, tasapainoa ja nilkan liikkuvuutta yhdellä jalalla.",
            steps: [
                "Ojenna toinen jalka eteen ja pidä tukijalan kantapää maassa.",
                "Laskeudu hallitusti täyteen syvyyteen.",
                "Ponnista suoraksi koko jalkapohjan läpi."
            ],
            tip: "Käytä matalaa penkkiä tai tankoa tukena harjoitellessa.",
            icon: "figure.run"
        ),
        AtlasExercise(
            id: "nordic-curl",
            name: "Takareisikääntö / Glute Bridge",
            group: .legs,
            primary: [.hamstrings, .glutes],
            secondary: [.lowerBack, .calves],
            packages: [.home, .gym],
            level: "Keskitaso",
            summary: "Suojaa polvia ja rakentaa räjähtävää takaketjun voimaa.",
            steps: [
                "Asetu selinmakuulle (tai polvilleen tuetuin nilkoin).",
                "Jännitä pakarat ja takareidet hallitussa liikkeessä.",
                "Tee 8–12 rauhallista toistoa."
            ],
            tip: "Pidä lantio suorassa äläkä yliojenna alaselkää.",
            icon: "figure.walk"
        ),
        AtlasExercise(
            id: "burpee-sprint",
            name: "Intervallikunto (Burpee / Hypyt)",
            group: .conditioning,
            primary: [.quads, .chest],
            secondary: [.abs, .calves, .deltoid],
            packages: [.outdoor, .home, .routine],
            level: "Perus",
            summary: "Nostaa sykettä nopeasti ilman välineitä.",
            steps: [
                "Tee 30 s työtä, 30 s lepoa × 6–8 kierrosta.",
                "Pidä rytmi tasaisena ja laskeudu pehmeästi päkiöille."
            ],
            tip: "Käytä Ajastin-välilehden HIIT-ajastinta.",
            icon: "flame.fill"
        ),
        AtlasExercise(
            id: "shoulder-mobility",
            name: "Olkapää & Lonkka -liikkuvuus",
            group: .mobility,
            primary: [.deltoid, .glutes],
            secondary: [.lats, .hamstrings, .lowerBack],
            packages: [.home, .outdoor, .routine],
            level: "Kaikki",
            summary: "Avaa rintarankaa, olkapäitä ja lonkkia ennen ja jälkeen treenin.",
            steps: [
                "Tee 60 s passiivinen roikunta tangossa.",
                "Tee 2 × 45 s syväkyykky-pito ja rintarangan kierrot."
            ],
            tip: "Hengitä syvään ulos venytyksen aikana.",
            icon: "figure.flexibility"
        )
    ]
}

// MARK: - Main Muscle Atlas View (Integrated inside Kuvat tab)

enum AtlasMode: String, CaseIterable {
    case map = "Lihas"
    case groups = "Ryhmät"
    case packages = "Ohjelmat"
}

struct MuscleAtlasView: View {
    @EnvironmentObject var guided: GuidedWorkoutController
    @EnvironmentObject var timer: TimerController
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isRegular: Bool { sizeClass == .regular }

    @State private var mode: AtlasMode = .map
    @State private var showingBack = false
    @State private var selectedMuscle: MuscleZone = .deltoid
    @State private var selectedGroup: MuscleGroup = .all
    @State private var selectedPackage: WorkoutPackageKind = .outdoor
    @State private var activeExercise: AtlasExercise?

    var body: some View {
        VStack(spacing: 12) {
            // Compact mode selector
            Picker("Näkymä", selection: $mode) {
                ForEach(AtlasMode.allCases, id: \.self) { m in
                    Text(lang.t(m.rawValue)).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 340)

            switch mode {
            case .map:
                interactiveMapPane
            case .groups:
                groupsPane
            case .packages:
                packagesPane
            }
        }
        .sheet(item: $activeExercise) { ex in
            ExerciseDetailSheet(exercise: ex)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - 1. Interactive Body Map (Text arranged around the visual)

    private var interactiveMapPane: some View {
        let zones = showingBack ? MuscleZone.backZones : MuscleZone.frontZones
        let matched = AtlasCatalog.exercises.filter {
            $0.primary.contains(selectedMuscle) || $0.secondary.contains(selectedMuscle)
        }

        return VStack(spacing: 12) {
            VStack(spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.t(selectedMuscle.rawValue))
                            .font(.headline)
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text(selectedMuscle.latinName)
                            .font(.caption)
                            .foregroundStyle(CaliTheme.gold)
                    }
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                            showingBack.toggle()
                            let list = showingBack ? MuscleZone.backZones : MuscleZone.frontZones
                            if !list.contains(selectedMuscle), let first = list.first {
                                selectedMuscle = first
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 12, weight: .semibold))
                            Text(lang.t(showingBack ? "Takaa" : "Edestä"))
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(CaliTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: false), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                }

                // Visual + surrounding muscle pills side by side
                HStack(alignment: .center, spacing: 12) {
                    CaliBodySilhouetteView(
                        isBack: showingBack,
                        primaryZones: [selectedMuscle],
                        secondaryZones: [],
                        onTapZone: { tapped in
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedMuscle = tapped
                            }
                        }
                    )
                    .frame(width: isRegular ? 190 : 152, height: isRegular ? 340 : 288)

                    VStack(spacing: 6) {
                        ForEach(zones) { z in
                            let isSel = z == selectedMuscle
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    selectedMuscle = z
                                }
                            } label: {
                                HStack {
                                    Text(lang.t(z.rawValue))
                                        .font(.system(size: 12.5, weight: isSel ? .bold : .medium))
                                        .foregroundStyle(isSel ? CaliTheme.gold : CaliTheme.fg)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    if isSel {
                                        Circle()
                                            .fill(CaliTheme.gold)
                                            .frame(width: 6, height: 6)
                                    }
                                }
                                .padding(.horizontal, 11).padding(.vertical, 8)
                                .background(isSel ? CaliTheme.gold.opacity(0.14) : CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(isSel ? CaliTheme.gold.opacity(0.65) : CaliTheme.border, lineWidth: isSel ? 1 : 0.7)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .caliGlassCard(strong: true)

            // Filtered exercises for selected muscle
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Harjoitukset · \(selectedMuscle.rawValue)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(matched.count) kpl")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }

                if matched.isEmpty {
                    Text("Ei vielä suoria harjoituksia tälle lihakselle.")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                        .padding(.vertical, 8)
                } else {
                    ForEach(matched) { ex in
                        exerciseRow(ex)
                    }
                }
            }
            .caliGlassCard()
        }
    }

    // MARK: - 2. Muscle Groups Pane

    private var groupsPane: some View {
        let filtered = selectedGroup == .all
            ? AtlasCatalog.exercises
            : AtlasCatalog.exercises.filter { $0.group == selectedGroup }

        return VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(MuscleGroup.allCases) { g in
                        let isSel = g == selectedGroup
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            selectedGroup = g
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: g.icon)
                                    .font(.system(size: 11.5))
                                Text(g.rawValue)
                                    .font(.caption.weight(isSel ? .bold : .medium))
                            }
                            .foregroundStyle(isSel ? .black : CaliTheme.fg)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(isSel ? CaliTheme.gold : CaliTheme.card2)
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(isSel ? CaliTheme.gold : CaliTheme.border, lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(filtered) { ex in
                    exerciseRow(ex)
                }
            }
            .caliGlassCard()
        }
    }

    // MARK: - 3. Workout Packages Pane (Ulko / Koti / Sali / Rutiinit)

    private var packagesPane: some View {
        let filtered = AtlasCatalog.exercises.filter { $0.packages.contains(selectedPackage) }

        return VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(WorkoutPackageKind.allCases) { pkg in
                    let isSel = pkg == selectedPackage
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedPackage = pkg
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: pkg.icon)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(pkg.accent)
                                Spacer()
                                if isSel {
                                    Circle().fill(pkg.accent).frame(width: 7, height: 7)
                                }
                            }
                            Text(pkg.rawValue)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(CaliTheme.fgStrong)
                            Text(pkg.subtitle)
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(isSel ? pkg.accent.opacity(0.12) : CaliTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(isSel ? pkg.accent.opacity(0.65) : CaliTheme.border, lineWidth: isSel ? 1.1 : 0.7)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(selectedPackage.rawValue) · Harjoitukset")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(filtered.count) kpl")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }

                Button {
                    startGuidedFromAtlas(title: "\(selectedPackage.rawValue) · Ohjattu", exercises: filtered)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.caption.weight(.bold))
                        Text(lang.t("Aloita ohjattu treeni"))
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("\(filtered.count) \(lang.t("liikettä"))")
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    .foregroundStyle(CaliTheme.gold)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(CaliTheme.gold.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.gold.opacity(0.45), lineWidth: 0.9))
                }
                .buttonStyle(.plain)

                ForEach(filtered) { ex in
                    exerciseRow(ex)
                }
            }
            .caliGlassCard()
        }
    }

    private func startGuidedFromAtlas(title: String, exercises: [AtlasExercise]) {
        guard !exercises.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let workoutExercises = exercises.prefix(8).map { ex in
            WorkoutExercise(
                id: "atlas_\(ex.id)",
                name: ex.name,
                muscles: ex.primary.map(\.rawValue).joined(separator: ", "),
                phase: "main",
                sets: 3,
                target: ex.name.lowercased().contains("pito") || ex.name.lowercased().contains("plank") || ex.name.lowercased().contains("lankku") ? "30–45 s" : "8–12",
                holdSeconds: ex.name.lowercased().contains("pito") || ex.name.lowercased().contains("plank") || ex.name.lowercased().contains("lankku") ? 35 : 0,
                restSeconds: 75,
                cue: ex.steps.first ?? ex.summary
            )
        }
        let program = WorkoutProgram(
            id: "atlas_prog_\(UUID().uuidString.prefix(8))",
            title: title,
            category: "full",
            level: "Kaikki tasot",
            summary: title,
            exercises: workoutExercises
        )
        guided.start(
            program: program,
            dateKey: CaliDate.iso(Date()),
            isFreestyle: false,
            customTitle: title,
            sound: timer.sound,
            volume: timer.volume,
            ticks: timer.countdownTicks
        )
        NotificationCenter.default.post(name: Notification.Name("caliOpenGuidedTab"), object: nil)
    }

    private func exerciseRow(_ ex: AtlasExercise) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            activeExercise = ex
        } label: {
            HStack(spacing: 12) {
                Image(systemName: ex.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(CaliTheme.gold)
                    .frame(width: 36, height: 36)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 0.7))

                VStack(alignment: .leading, spacing: 2) {
                    Text(ex.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Text(ex.primary.map(\.rawValue).joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }
                Spacer()
                Text(ex.level)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(CaliTheme.fgDim)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(CaliTheme.card2)
                    .clipShape(Capsule())
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgDim)
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Exercise Detail Sheet (Lihas / Kuva / Ohje)

private enum ExerciseDetailTab: String, CaseIterable {
    case muscle = "Lihas"
    case visual = "Kuva"
    case guide = "Ohje"
}

struct ExerciseDetailSheet: View {
    let exercise: AtlasExercise
    @Environment(\.dismiss) private var dismiss
    @State private var tab: ExerciseDetailTab = .muscle

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Text(exercise.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .multilineTextAlignment(.center)
                        Text("\(exercise.group.rawValue) · \(exercise.level)")
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                    }

                    Picker("Osio", selection: $tab) {
                        ForEach(ExerciseDetailTab.allCases, id: \.self) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch tab {
                    case .muscle:
                        VStack(spacing: 12) {
                            HStack(spacing: 14) {
                                VStack(spacing: 6) {
                                    Text("Edestä")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                    CaliBodySilhouetteView(
                                        isBack: false,
                                        primaryZones: Set(exercise.primary),
                                        secondaryZones: Set(exercise.secondary),
                                        onTapZone: nil
                                    )
                                    .frame(width: 138, height: 260)
                                }
                                VStack(spacing: 6) {
                                    Text("Takaa")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(CaliTheme.fgDim)
                                    CaliBodySilhouetteView(
                                        isBack: true,
                                        primaryZones: Set(exercise.primary),
                                        secondaryZones: Set(exercise.secondary),
                                        onTapZone: nil
                                    )
                                    .frame(width: 138, height: 260)
                                }
                            }
                            .frame(maxWidth: .infinity)

                            // Compact legend
                            HStack(spacing: 16) {
                                HStack(spacing: 6) {
                                    Circle().fill(CaliTheme.gold).frame(width: 8, height: 8)
                                    Text("Päälihas: \(exercise.primary.map(\.rawValue).joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgStrong)
                                }
                            }
                            if !exercise.secondary.isEmpty {
                                HStack(spacing: 6) {
                                    Circle().fill(CaliTheme.todayBlue).frame(width: 8, height: 8)
                                    Text("Tukilihakset: \(exercise.secondary.map(\.rawValue).joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgDim)
                                }
                            }
                        }
                        .caliGlassCard(strong: true)

                    case .visual:
                        VStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color.black)
                                    .frame(height: 240)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: false), lineWidth: 0.9)
                                    )
                                VStack(spacing: 8) {
                                    ExerciseMotionView(exercise: exercise)
                                        .frame(height: 165)
                                    Text(exercise.summary)
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 18)
                                }
                                .padding(.vertical, 10)
                            }
                            HStack(spacing: 8) {
                                ForEach(exercise.packages) { pkg in
                                    HStack(spacing: 4) {
                                        Image(systemName: pkg.icon).font(.caption2)
                                        Text(pkg.rawValue).font(.caption2.weight(.semibold))
                                    }
                                    .foregroundStyle(pkg.accent)
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(pkg.accent.opacity(0.12))
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        .caliGlassCard()

                    case .guide:
                        VStack(alignment: .leading, spacing: 12) {
                            Text(exercise.summary)
                                .font(.subheadline)
                                .foregroundStyle(CaliTheme.fgStrong)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Suoritus")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(CaliTheme.gold)
                                ForEach(Array(exercise.steps.enumerated()), id: \.offset) { idx, step in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("\(idx + 1).")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(CaliTheme.gold)
                                        Text(step)
                                            .font(.subheadline)
                                            .foregroundStyle(CaliTheme.fg)
                                    }
                                }
                            }

                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.todayBlue)
                                Text(exercise.tip)
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .caliGlassCard()
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Valmis") { dismiss() }
                        .foregroundStyle(CaliTheme.gold)
                }
            }
        }
    }
}

// MARK: - WorkoutType → Active Muscle Zones Mapping

extension MuscleZone {
    static func zones(for type: WorkoutType) -> (primary: Set<MuscleZone>, secondary: Set<MuscleZone>) {
        switch type {
        case .push:
            return ([.chest, .deltoid, .triceps], [.abs, .forearms])
        case .pull:
            return ([.lats, .biceps, .traps], [.forearms, .lowerBack, .abs])
        case .leg:
            return ([.quads, .glutes, .hamstrings], [.calves, .adductors, .tibialis])
        case .core:
            return ([.abs, .obliques, .lowerBack], [.glutes, .quads])
        case .legcore:
            return ([.quads, .glutes, .abs, .obliques], [.hamstrings, .calves, .lowerBack])
        case .upper:
            return ([.chest, .lats, .deltoid], [.biceps, .triceps, .traps, .abs])
        case .full:
            return ([.chest, .lats, .quads, .glutes, .abs], [.deltoid, .biceps, .triceps, .hamstrings, .calves])
        case .skill:
            return ([.deltoid, .abs, .forearms, .lats], [.chest, .triceps, .biceps, .obliques])
        case .rest, .sick, .miss:
            return ([], [])
        }
    }
}

// MARK: - Realistic OLED Anatomical Body Silhouette

struct CaliBodySilhouetteView: View {
    let isBack: Bool
    let primaryZones: Set<MuscleZone>
    let secondaryZones: Set<MuscleZone>
    let onTapZone: ((MuscleZone) -> Void)?

    private struct AnatomicalRegion {
        let zone: MuscleZone
        let hitRects: [CGRect]
        let buildPath: (CGSize) -> Path
    }

    private func pt(_ x: CGFloat, _ y: CGFloat, _ s: CGSize) -> CGPoint {
        CGPoint(x: x * s.width, y: y * s.height)
    }

    private func poly(_ pts: [(CGFloat, CGFloat)], in s: CGSize) -> Path {
        var p = Path()
        guard pts.count >= 3 else { return p }
        let cgPts = pts.map { pt($0.0, $0.1, s) }
        let count = cgPts.count
        let firstMid = CGPoint(
            x: (cgPts[count - 1].x + cgPts[0].x) * 0.5,
            y: (cgPts[count - 1].y + cgPts[0].y) * 0.5
        )
        p.move(to: firstMid)
        for i in 0..<count {
            let cur = cgPts[i]
            let next = cgPts[(i + 1) % count]
            let mid = CGPoint(x: (cur.x + next.x) * 0.5, y: (cur.y + next.y) * 0.5)
            p.addQuadCurve(to: mid, control: cur)
        }
        p.closeSubpath()
        return p
    }

    private func mirrored(_ pts: [(CGFloat, CGFloat)], in s: CGSize) -> Path {
        var p = poly(pts, in: s)
        let right = pts.map { (1.0 - $0.0, $0.1) }
        p.addPath(poly(right, in: s))
        return p
    }

    private func bodyOutline(in s: CGSize) -> Path {
        var p = Path()
        // Sculpted anatomical head (cranium + jaw taper)
        p.addPath(poly([
            (0.455, 0.025), (0.545, 0.025),
            (0.578, 0.055), (0.572, 0.095),
            (0.545, 0.122), (0.500, 0.132), (0.455, 0.122),
            (0.428, 0.095), (0.422, 0.055)
        ], in: s))
        // Full anatomical body contour (neck, traps, delts, arms, fists, V-taper torso, hips, quads, knees, calves, feet)
        p.addPath(poly([
            (0.455, 0.122), (0.545, 0.122),
            (0.558, 0.152), (0.640, 0.168), (0.745, 0.185), (0.805, 0.225),
            (0.835, 0.295), (0.858, 0.375), (0.885, 0.455), (0.892, 0.515),
            (0.862, 0.548), (0.822, 0.542), (0.805, 0.495), (0.790, 0.430),
            (0.765, 0.355), (0.732, 0.285), (0.708, 0.340), (0.678, 0.410),
            (0.662, 0.468), (0.692, 0.518), (0.715, 0.595), (0.702, 0.675),
            (0.672, 0.745), (0.688, 0.825), (0.665, 0.905), (0.652, 0.948),
            (0.695, 0.978), (0.605, 0.980), (0.585, 0.942), (0.580, 0.855),
            (0.562, 0.755), (0.558, 0.655), (0.525, 0.552), (0.500, 0.542),
            (0.475, 0.552), (0.442, 0.655), (0.438, 0.755), (0.420, 0.855),
            (0.415, 0.942), (0.395, 0.980), (0.305, 0.978), (0.348, 0.948),
            (0.335, 0.905), (0.312, 0.825), (0.328, 0.745), (0.298, 0.675),
            (0.285, 0.595), (0.308, 0.518), (0.338, 0.468), (0.322, 0.410),
            (0.292, 0.340), (0.268, 0.285), (0.235, 0.355), (0.210, 0.430),
            (0.195, 0.495), (0.178, 0.542), (0.138, 0.548), (0.108, 0.515),
            (0.115, 0.455), (0.142, 0.375), (0.165, 0.295), (0.195, 0.225),
            (0.255, 0.185), (0.360, 0.168), (0.442, 0.152)
        ], in: s))
        return p
    }

    private func detailLines(in s: CGSize) -> Path {
        var p = Path()
        // Center sternum / spine line
        p.move(to: pt(0.50, 0.175, s))
        p.addLine(to: pt(0.50, isBack ? 0.495 : 0.485, s))
        if !isBack {
            // Clavicle collarbones
            p.move(to: pt(0.33, 0.178, s))
            p.addQuadCurve(to: pt(0.50, 0.188, s), control: pt(0.42, 0.172, s))
            p.addQuadCurve(to: pt(0.67, 0.178, s), control: pt(0.58, 0.172, s))
            // Ribcage / serratus subtle contour
            p.move(to: pt(0.34, 0.285, s))
            p.addQuadCurve(to: pt(0.36, 0.365, s), control: pt(0.33, 0.325, s))
            p.move(to: pt(0.66, 0.285, s))
            p.addQuadCurve(to: pt(0.64, 0.365, s), control: pt(0.67, 0.325, s))
        } else {
            // Scapula shoulder-blade contour lines
            p.move(to: pt(0.35, 0.215, s))
            p.addQuadCurve(to: pt(0.45, 0.285, s), control: pt(0.38, 0.275, s))
            p.move(to: pt(0.65, 0.215, s))
            p.addQuadCurve(to: pt(0.55, 0.285, s), control: pt(0.62, 0.275, s))
        }
        return p
    }

    private var regions: [AnatomicalRegion] {
        if !isBack {
            return [
                AnatomicalRegion(
                    zone: .deltoid,
                    hitRects: [CGRect(x: 0.16, y: 0.16, width: 0.14, height: 0.10), CGRect(x: 0.70, y: 0.16, width: 0.14, height: 0.10)],
                    buildPath: { s in mirrored([(0.295, 0.168), (0.205, 0.195), (0.175, 0.255), (0.245, 0.275), (0.305, 0.215)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .chest,
                    hitRects: [CGRect(x: 0.30, y: 0.18, width: 0.40, height: 0.10)],
                    buildPath: { s in mirrored([(0.492, 0.182), (0.325, 0.185), (0.302, 0.235), (0.345, 0.278), (0.490, 0.272)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .biceps,
                    hitRects: [CGRect(x: 0.14, y: 0.26, width: 0.12, height: 0.12), CGRect(x: 0.74, y: 0.26, width: 0.12, height: 0.12)],
                    buildPath: { s in mirrored([(0.245, 0.272), (0.175, 0.265), (0.155, 0.345), (0.195, 0.388), (0.255, 0.345)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .forearms,
                    hitRects: [CGRect(x: 0.10, y: 0.38, width: 0.12, height: 0.14), CGRect(x: 0.78, y: 0.38, width: 0.12, height: 0.14)],
                    buildPath: { s in mirrored([(0.195, 0.392), (0.148, 0.382), (0.118, 0.488), (0.168, 0.505), (0.205, 0.445)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .abs,
                    hitRects: [CGRect(x: 0.40, y: 0.28, width: 0.20, height: 0.20)],
                    buildPath: { s in
                        var p = Path()
                        // 6-pack sculpted pairs + lower ab
                        for row in 0..<3 {
                            let y0 = 0.288 + CGFloat(row) * 0.056
                            let y1 = y0 + 0.048
                            p.addPath(mirrored([(0.492, y0), (0.415, y0 + 0.004), (0.422, y1), (0.492, y1)], in: s))
                        }
                        p.addPath(poly([(0.43, 0.456), (0.57, 0.456), (0.535, 0.505), (0.465, 0.505)], in: s))
                        return p
                    }
                ),
                AnatomicalRegion(
                    zone: .obliques,
                    hitRects: [CGRect(x: 0.31, y: 0.29, width: 0.09, height: 0.17), CGRect(x: 0.60, y: 0.29, width: 0.09, height: 0.17)],
                    buildPath: { s in mirrored([(0.405, 0.295), (0.325, 0.285), (0.318, 0.375), (0.345, 0.455), (0.415, 0.455)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .quads,
                    hitRects: [CGRect(x: 0.28, y: 0.51, width: 0.17, height: 0.22), CGRect(x: 0.55, y: 0.51, width: 0.17, height: 0.22)],
                    buildPath: { s in mirrored([(0.435, 0.525), (0.315, 0.515), (0.295, 0.615), (0.335, 0.725), (0.425, 0.725), (0.445, 0.625)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .adductors,
                    hitRects: [CGRect(x: 0.43, y: 0.52, width: 0.14, height: 0.15)],
                    buildPath: { s in mirrored([(0.485, 0.535), (0.445, 0.535), (0.435, 0.665), (0.465, 0.665)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .tibialis,
                    hitRects: [CGRect(x: 0.30, y: 0.75, width: 0.13, height: 0.18), CGRect(x: 0.57, y: 0.75, width: 0.13, height: 0.18)],
                    buildPath: { s in mirrored([(0.418, 0.755), (0.335, 0.755), (0.318, 0.845), (0.355, 0.925), (0.405, 0.925), (0.425, 0.835)], in: s) }
                )
            ]
        } else {
            return [
                AnatomicalRegion(
                    zone: .traps,
                    hitRects: [CGRect(x: 0.34, y: 0.14, width: 0.32, height: 0.10)],
                    buildPath: { s in poly([(0.45, 0.138), (0.55, 0.138), (0.675, 0.185), (0.585, 0.245), (0.50, 0.275), (0.415, 0.245), (0.325, 0.185)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .lats,
                    hitRects: [CGRect(x: 0.29, y: 0.23, width: 0.42, height: 0.15)],
                    buildPath: { s in mirrored([(0.485, 0.255), (0.315, 0.225), (0.305, 0.315), (0.355, 0.395), (0.475, 0.385)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .triceps,
                    hitRects: [CGRect(x: 0.14, y: 0.25, width: 0.12, height: 0.13), CGRect(x: 0.74, y: 0.25, width: 0.12, height: 0.13)],
                    buildPath: { s in mirrored([(0.255, 0.255), (0.175, 0.255), (0.152, 0.345), (0.195, 0.388), (0.252, 0.345)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .lowerBack,
                    hitRects: [CGRect(x: 0.38, y: 0.38, width: 0.24, height: 0.10)],
                    buildPath: { s in mirrored([(0.492, 0.388), (0.385, 0.395), (0.395, 0.475), (0.492, 0.478)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .glutes,
                    hitRects: [CGRect(x: 0.30, y: 0.48, width: 0.40, height: 0.12)],
                    buildPath: { s in mirrored([(0.492, 0.488), (0.325, 0.488), (0.302, 0.555), (0.345, 0.605), (0.490, 0.595)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .hamstrings,
                    hitRects: [CGRect(x: 0.29, y: 0.60, width: 0.16, height: 0.15), CGRect(x: 0.55, y: 0.60, width: 0.16, height: 0.15)],
                    buildPath: { s in mirrored([(0.455, 0.612), (0.325, 0.612), (0.312, 0.695), (0.348, 0.748), (0.432, 0.748)], in: s) }
                ),
                AnatomicalRegion(
                    zone: .calves,
                    hitRects: [CGRect(x: 0.30, y: 0.75, width: 0.13, height: 0.17), CGRect(x: 0.57, y: 0.75, width: 0.13, height: 0.17)],
                    buildPath: { s in mirrored([(0.422, 0.762), (0.335, 0.762), (0.312, 0.835), (0.352, 0.915), (0.405, 0.915), (0.428, 0.835)], in: s) }
                )
            ]
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            Canvas { ctx, size in
                let outline = bodyOutline(in: size)
                // Carved stone / marble chiaroscuro body gradient
                let stoneGrad = Gradient(colors: [
                    Color(white: 0.24),
                    Color(white: 0.14),
                    Color(white: 0.08)
                ])
                ctx.fill(
                    outline,
                    with: .linearGradient(
                        stoneGrad,
                        startPoint: CGPoint(x: size.width * 0.25, y: 0),
                        endPoint: CGPoint(x: size.width * 0.85, y: size.height)
                    )
                )
                ctx.stroke(outline, with: .color(Color.white.opacity(0.32)), lineWidth: 1.2)
                ctx.stroke(detailLines(in: size), with: .color(Color.white.opacity(0.20)), lineWidth: 0.9)

                for region in regions {
                    let isPrimary = primaryZones.contains(region.zone)
                    let isSecondary = secondaryZones.contains(region.zone)
                    let path = region.buildPath(size)

                    if isPrimary {
                        ctx.drawLayer { layer in
                            layer.addFilter(.shadow(color: CaliTheme.gold.opacity(0.65), radius: 8))
                            layer.fill(
                                path,
                                with: .linearGradient(
                                    Gradient(colors: [Color(red: 1.0, green: 0.82, blue: 0.36), CaliTheme.gold]),
                                    startPoint: CGPoint(x: 0, y: 0),
                                    endPoint: CGPoint(x: size.width, y: size.height)
                                )
                            )
                        }
                        ctx.stroke(path, with: .color(Color.white.opacity(0.75)), lineWidth: 1.1)
                    } else if isSecondary {
                        ctx.drawLayer { layer in
                            layer.addFilter(.shadow(color: CaliTheme.todayBlue.opacity(0.55), radius: 6))
                            layer.fill(path, with: .color(CaliTheme.todayBlue.opacity(0.78)))
                        }
                        ctx.stroke(path, with: .color(CaliTheme.todayBlue.opacity(0.95)), lineWidth: 0.9)
                    } else {
                        // Chiseled stone relief shading for inactive muscles
                        ctx.fill(
                            path,
                            with: .linearGradient(
                                Gradient(colors: [Color(white: 0.30), Color(white: 0.16)]),
                                startPoint: CGPoint(x: size.width * 0.2, y: 0),
                                endPoint: CGPoint(x: size.width * 0.8, y: size.height)
                            )
                        )
                        ctx.stroke(path, with: .color(Color.white.opacity(0.18)), lineWidth: 0.7)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { loc in
                guard let onTapZone else { return }
                let nx = loc.x / max(w, 1)
                let ny = loc.y / max(h, 1)
                for region in regions {
                    for r in region.hitRects {
                        if r.insetBy(dx: -0.025, dy: -0.02).contains(CGPoint(x: nx, y: ny)) {
                            onTapZone(region.zone)
                            return
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Sculpted CALI Humanoid 60fps Exercise Animations (No stick figures!)

struct ExerciseMotionView: View {
    let exercise: AtlasExercise

    private enum MotionKind {
        case pullUp, dip, pushUp, pike, row, squat, lunge, calf, legRaise, plank, crunch, bridge, burpee, mobility, curl
    }

    private var kind: MotionKind {
        let n = exercise.name.lowercased()
        if n.contains("burpee") || n.contains("hypyt") || n.contains("intervalli") || n.contains("kunto") { return .burpee }
        if n.contains("liikkuvuus") || n.contains("venyttely") || n.contains("lonkka") || n.contains("mobil") { return .mobility }
        if n.contains("leuanveto") || n.contains("pull") || n.contains("chin") || n.contains("muscle-up") { return .pullUp }
        if n.contains("dippi") || n.contains("dip") { return .dip }
        if n.contains("pike") || n.contains("hspu") || n.contains("käsilläseisonta") || n.contains("pystypunnerrus") { return .pike }
        if n.contains("punnerrus") || n.contains("push") { return .pushUp }
        if n.contains("soutu") || n.contains("row") { return .row }
        if n.contains("kyykky") || n.contains("squat") || n.contains("pistooli") { return .squat }
        if n.contains("askelkyykky") || n.contains("bulgar") || n.contains("lunge") { return .lunge }
        if n.contains("pohje") || n.contains("calf") || n.contains("sääri") || n.contains("tibialis") { return .calf }
        if n.contains("jalannosto") || n.contains("l-sit") || n.contains("polvennosto") || n.contains("dragon") { return .legRaise }
        if n.contains("lankku") || n.contains("plank") || n.contains("hollow") || n.contains("pito") { return .plank }
        if n.contains("rutistus") || n.contains("vatsa") || n.contains("kierto") || n.contains("oblique") { return .crunch }
        if n.contains("silta") || n.contains("lantio") || n.contains("selän ojennus") || n.contains("superman") || n.contains("maastaveto") { return .bridge }
        return .curl
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let phase = (sin(t * 2.3) + 1.0) * 0.5 // 0...1 smooth rep cycle

            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5
                let gold = Color(white: 0.62) // Chiseled monochrome stone warrior body
                let goldLight = Color(white: 0.84)
                let shorts = Color(white: 0.14) // Dark draped waist wrap & wrist wrap
                let outline = Color.black.opacity(0.75)
                let barColor = Color.white.opacity(0.32)

                // Sculpted tapered athletic limb (muscular capsule with dark comic outline)
                func muscleLimb(_ a: CGPoint, _ b: CGPoint, w1: CGFloat, w2: CGFloat, color: Color = gold) {
                    let dx = b.x - a.x, dy = b.y - a.y
                    let len = max(1, hypot(dx, dy))
                    let nx = -dy / len, ny = dx / len
                    var p = Path()
                    p.move(to: CGPoint(x: a.x + nx * w1, y: a.y + ny * w1))
                    p.addLine(to: CGPoint(x: b.x + nx * w2, y: b.y + ny * w2))
                    p.addArc(center: b, radius: w2, startAngle: .radians(atan2(ny, nx)), endAngle: .radians(atan2(-ny, -nx)), clockwise: false)
                    p.addLine(to: CGPoint(x: a.x - nx * w1, y: a.y - ny * w1))
                    p.addArc(center: a, radius: w1, startAngle: .radians(atan2(-ny, -nx)), endAngle: .radians(atan2(ny, nx)), clockwise: false)
                    p.closeSubpath()
                    ctx.fill(p, with: .color(color))
                    ctx.stroke(p, with: .color(outline), lineWidth: 1.2)
                }

                // Sculpted V-taper athletic torso
                func torso(_ shL: CGPoint, _ shR: CGPoint, _ hipL: CGPoint, _ hipR: CGPoint) {
                    var p = Path()
                    p.move(to: shL)
                    p.addLine(to: shR)
                    p.addLine(to: hipR)
                    p.addLine(to: hipL)
                    p.closeSubpath()
                    ctx.fill(p, with: .linearGradient(Gradient(colors: [goldLight, gold]), startPoint: shL, endPoint: hipR))
                    ctx.stroke(p, with: .color(outline), lineWidth: 1.3)
                    // Athletic shorts band at hip
                    var sp = Path()
                    let midL = CGPoint(x: hipL.x, y: hipL.y - 4)
                    let midR = CGPoint(x: hipR.x, y: hipR.y - 4)
                    sp.move(to: midL); sp.addLine(to: midR)
                    sp.addLine(to: CGPoint(x: hipR.x + 2, y: hipR.y + 11))
                    sp.addLine(to: CGPoint(x: hipL.x - 2, y: hipL.y + 11))
                    sp.closeSubpath()
                    ctx.fill(sp, with: .color(shorts))
                    ctx.stroke(sp, with: .color(outline), lineWidth: 1.1)
                }

                // Signature CALI golden head with glowing white eyes
                func caliHead(_ pt: CGPoint, r: CGFloat = 11.5) {
                    let rect = CGRect(x: pt.x - r * 0.88, y: pt.y - r, width: r * 1.76, height: r * 2.0)
                    let hp = Path(ellipseIn: rect)
                    ctx.fill(hp, with: .linearGradient(Gradient(colors: [goldLight, gold]), startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                    ctx.stroke(hp, with: .color(outline), lineWidth: 1.3)
                    // Glowing white CALI eyes
                    let eyeL = CGRect(x: pt.x - r * 0.42, y: pt.y - r * 0.12, width: r * 0.30, height: r * 0.18)
                    let eyeR = CGRect(x: pt.x + r * 0.12, y: pt.y - r * 0.12, width: r * 0.30, height: r * 0.18)
                    ctx.fill(Path(ellipseIn: eyeL), with: .color(.white))
                    ctx.fill(Path(ellipseIn: eyeR), with: .color(.white))
                }

                func bar(_ y: CGFloat) {
                    var p = Path()
                    p.move(to: CGPoint(x: w * 0.12, y: y))
                    p.addLine(to: CGPoint(x: w * 0.88, y: y))
                    ctx.stroke(p, with: .color(barColor), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }

                switch kind {
                case .pullUp:
                    let barY = h * 0.15
                    bar(barY)
                    let lift = CGFloat(phase) * h * 0.24
                    let headPt = CGPoint(x: cx, y: h * 0.44 - lift)
                    let shL = CGPoint(x: cx - 18, y: headPt.y + 15)
                    let shR = CGPoint(x: cx + 18, y: headPt.y + 15)
                    let hipL = CGPoint(x: cx - 11, y: headPt.y + 52)
                    let hipR = CGPoint(x: cx + 11, y: headPt.y + 52)
                    let handL = CGPoint(x: cx - 28, y: barY)
                    let handR = CGPoint(x: cx + 28, y: barY)
                    let elbL = CGPoint(x: cx - 34 - CGFloat(phase) * 8, y: (handL.y + shL.y) * 0.5 + 4)
                    let elbR = CGPoint(x: cx + 34 + CGFloat(phase) * 8, y: (handR.y + shR.y) * 0.5 + 4)
                    muscleLimb(hipL, CGPoint(x: cx - 12, y: hipL.y + 38), w1: 6.5, w2: 4.5)
                    muscleLimb(hipR, CGPoint(x: cx + 12, y: hipR.y + 38), w1: 6.5, w2: 4.5)
                    torso(shL, shR, hipL, hipR)
                    muscleLimb(shL, elbL, w1: 6.5, w2: 5.0); muscleLimb(elbL, handL, w1: 5.0, w2: 4.0)
                    muscleLimb(shR, elbR, w1: 6.5, w2: 5.0); muscleLimb(elbR, handR, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(headPt)

                case .dip:
                    let barY = h * 0.56
                    bar(barY)
                    let drop = CGFloat(phase) * h * 0.17
                    let headPt = CGPoint(x: cx, y: h * 0.23 + drop)
                    let shL = CGPoint(x: cx - 18, y: headPt.y + 15)
                    let shR = CGPoint(x: cx + 18, y: headPt.y + 15)
                    let hipL = CGPoint(x: cx - 11, y: headPt.y + 52)
                    let hipR = CGPoint(x: cx + 11, y: headPt.y + 52)
                    let handL = CGPoint(x: cx - 26, y: barY)
                    let handR = CGPoint(x: cx + 26, y: barY)
                    let elbL = CGPoint(x: cx - 32, y: shL.y + 16 - drop * 0.4)
                    let elbR = CGPoint(x: cx + 32, y: shR.y + 16 - drop * 0.4)
                    muscleLimb(hipL, CGPoint(x: cx - 11, y: hipL.y + 34), w1: 6.5, w2: 4.5)
                    muscleLimb(hipR, CGPoint(x: cx + 11, y: hipR.y + 34), w1: 6.5, w2: 4.5)
                    torso(shL, shR, hipL, hipR)
                    muscleLimb(shL, elbL, w1: 6.5, w2: 5.0); muscleLimb(elbL, handL, w1: 5.0, w2: 4.0)
                    muscleLimb(shR, elbR, w1: 6.5, w2: 5.0); muscleLimb(elbR, handR, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(headPt)

                case .pushUp:
                    let fl = h * 0.80
                    bar(fl)
                    let drop = CGFloat(phase) * 24
                    let hand = CGPoint(x: cx + 36, y: fl)
                    let foot = CGPoint(x: cx - 56, y: fl)
                    let sh = CGPoint(x: cx + 32, y: fl - 42 + drop)
                    let hip = CGPoint(x: cx - 12, y: fl - 26 + drop * 0.55)
                    let elb = CGPoint(x: cx + 18, y: fl - 20 + drop * 0.6)
                    muscleLimb(foot, hip, w1: 5.0, w2: 7.5)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    muscleLimb(sh, elb, w1: 6.5, w2: 5.0); muscleLimb(elb, hand, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(CGPoint(x: sh.x + 17, y: sh.y - 6))

                case .pike:
                    let fl = h * 0.84
                    bar(fl)
                    let drop = CGFloat(phase) * 24
                    let hand = CGPoint(x: cx + 34, y: fl)
                    let foot = CGPoint(x: cx - 44, y: fl)
                    let hip = CGPoint(x: cx - 6, y: fl - 74)
                    let sh = CGPoint(x: cx + 24, y: fl - 42 + drop)
                    let elb = CGPoint(x: cx + 40, y: fl - 20 + drop * 0.5)
                    muscleLimb(foot, hip, w1: 5.0, w2: 7.5)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    muscleLimb(sh, elb, w1: 6.5, w2: 5.0); muscleLimb(elb, hand, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(CGPoint(x: sh.x + 8, y: sh.y + 14))

                case .row:
                    let barY = h * 0.34
                    bar(barY)
                    let pull = CGFloat(phase) * 26
                    let foot = CGPoint(x: cx - 54, y: h * 0.82)
                    let hand = CGPoint(x: cx + 26, y: barY)
                    let sh = CGPoint(x: cx + 24, y: h * 0.66 - pull)
                    let hip = CGPoint(x: cx - 16, y: h * 0.74 - pull * 0.5)
                    let elb = CGPoint(x: cx + 38, y: (hand.y + sh.y) * 0.5)
                    muscleLimb(foot, hip, w1: 5.0, w2: 7.5)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    muscleLimb(sh, elb, w1: 6.5, w2: 5.0); muscleLimb(elb, hand, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(CGPoint(x: sh.x + 17, y: sh.y - 4))

                case .squat:
                    let fl = h * 0.86
                    bar(fl)
                    let drop = CGFloat(phase) * 34
                    let foot = CGPoint(x: cx - 6, y: fl)
                    let knee = CGPoint(x: cx + 12 + CGFloat(phase) * 16, y: fl - 34 + drop * 0.25)
                    let hip = CGPoint(x: cx - 12 - CGFloat(phase) * 14, y: fl - 64 + drop)
                    let sh = CGPoint(x: cx + 2, y: hip.y - 36)
                    muscleLimb(foot, knee, w1: 5.0, w2: 6.5)
                    muscleLimb(knee, hip, w1: 7.0, w2: 9.0, color: shorts)
                    muscleLimb(hip, sh, w1: 9.0, w2: 11.0)
                    muscleLimb(sh, CGPoint(x: sh.x + 28, y: sh.y + 4), w1: 5.5, w2: 4.0)
                    caliHead(CGPoint(x: sh.x + 2, y: sh.y - 16))

                case .lunge:
                    let fl = h * 0.86
                    bar(fl)
                    let drop = CGFloat(phase) * 26
                    let fFoot = CGPoint(x: cx + 32, y: fl)
                    let bFoot = CGPoint(x: cx - 38, y: fl)
                    let hip = CGPoint(x: cx, y: fl - 56 + drop)
                    let fKnee = CGPoint(x: cx + 30, y: fl - 30 + drop * 0.3)
                    let bKnee = CGPoint(x: cx - 18, y: fl - 28 + drop * 0.85)
                    let sh = CGPoint(x: cx + 2, y: hip.y - 36)
                    muscleLimb(bFoot, bKnee, w1: 4.5, w2: 6.0); muscleLimb(bKnee, hip, w1: 6.5, w2: 8.0, color: shorts)
                    muscleLimb(fFoot, fKnee, w1: 5.0, w2: 6.5); muscleLimb(fKnee, hip, w1: 7.0, w2: 8.5)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    caliHead(CGPoint(x: sh.x, y: sh.y - 16))

                case .calf:
                    let fl = h * 0.86
                    bar(fl)
                    let rise = CGFloat(phase) * 16
                    let toe = CGPoint(x: cx + 8, y: fl)
                    let ankle = CGPoint(x: cx - 4, y: fl - 6 - rise)
                    let knee = CGPoint(x: cx, y: fl - 42 - rise)
                    let hip = CGPoint(x: cx, y: fl - 78 - rise)
                    let sh = CGPoint(x: cx, y: hip.y - 36)
                    muscleLimb(toe, ankle, w1: 4.5, w2: 5.0)
                    muscleLimb(ankle, knee, w1: 5.0, w2: 7.0)
                    muscleLimb(knee, hip, w1: 7.0, w2: 8.5, color: shorts)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    caliHead(CGPoint(x: sh.x, y: sh.y - 15))

                case .legRaise:
                    let barY = h * 0.14
                    bar(barY)
                    let hand = CGPoint(x: cx - 6, y: barY)
                    let sh = CGPoint(x: cx - 6, y: barY + 34)
                    let hip = CGPoint(x: cx - 6, y: sh.y + 38)
                    let angle = CGFloat(phase) * (.pi * 0.48)
                    let foot = CGPoint(x: hip.x + sin(angle) * 48, y: hip.y + cos(angle) * 48)
                    muscleLimb(hand, sh, w1: 4.5, w2: 6.0, color: shorts)
                    muscleLimb(sh, hip, w1: 10.0, w2: 8.5)
                    muscleLimb(hip, foot, w1: 7.5, w2: 5.0)
                    caliHead(CGPoint(x: sh.x + 4, y: sh.y - 12))

                case .plank:
                    let fl = h * 0.78
                    bar(fl)
                    let breath = CGFloat(phase) * 3
                    let foot = CGPoint(x: cx - 54, y: fl)
                    let hip = CGPoint(x: cx - 6, y: fl - 26 - breath)
                    let sh = CGPoint(x: cx + 38, y: fl - 30 - breath)
                    let elb = CGPoint(x: cx + 36, y: fl)
                    let hand = CGPoint(x: cx + 52, y: fl)
                    muscleLimb(foot, hip, w1: 5.0, w2: 7.5)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    muscleLimb(sh, elb, w1: 6.0, w2: 5.0); muscleLimb(elb, hand, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(CGPoint(x: sh.x + 16, y: sh.y - 6))

                case .crunch:
                    let fl = h * 0.82
                    bar(fl)
                    let curl = CGFloat(phase) * 28
                    let foot = CGPoint(x: cx + 46, y: fl)
                    let knee = CGPoint(x: cx + 26, y: fl - 28)
                    let hip = CGPoint(x: cx - 2, y: fl - 6)
                    let sh = CGPoint(x: cx - 36 + curl * 0.45, y: fl - 14 - curl)
                    muscleLimb(foot, knee, w1: 4.5, w2: 6.0); muscleLimb(knee, hip, w1: 6.5, w2: 8.0, color: shorts)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    caliHead(CGPoint(x: sh.x - 10, y: sh.y - 10))

                case .bridge:
                    let fl = h * 0.82
                    bar(fl)
                    let lift = CGFloat(phase) * 26
                    let foot = CGPoint(x: cx + 44, y: fl)
                    let knee = CGPoint(x: cx + 28, y: fl - 34)
                    let hip = CGPoint(x: cx - 2, y: fl - 8 - lift)
                    let sh = CGPoint(x: cx - 40, y: fl - 8)
                    muscleLimb(foot, knee, w1: 4.5, w2: 6.0); muscleLimb(knee, hip, w1: 6.5, w2: 8.0, color: shorts)
                    muscleLimb(hip, sh, w1: 8.5, w2: 10.5)
                    caliHead(CGPoint(x: sh.x - 14, y: sh.y - 4))

                case .burpee:
                    let fl = h * 0.84
                    bar(fl)
                    let jump = CGFloat(phase) * 32
                    let headPt = CGPoint(x: cx, y: fl - 102 - jump)
                    let shL = CGPoint(x: cx - 16, y: headPt.y + 15)
                    let shR = CGPoint(x: cx + 16, y: headPt.y + 15)
                    let hipL = CGPoint(x: cx - 10, y: headPt.y + 50)
                    let hipR = CGPoint(x: cx + 10, y: headPt.y + 50)
                    muscleLimb(hipL, CGPoint(x: cx - 12, y: fl - jump), w1: 6.5, w2: 4.5)
                    muscleLimb(hipR, CGPoint(x: cx + 12, y: fl - jump), w1: 6.5, w2: 4.5)
                    torso(shL, shR, hipL, hipR)
                    muscleLimb(shL, CGPoint(x: cx - 22, y: shL.y - 24 - jump * 0.2), w1: 5.5, w2: 4.0)
                    muscleLimb(shR, CGPoint(x: cx + 22, y: shR.y - 24 - jump * 0.2), w1: 5.5, w2: 4.0, color: shorts)
                    caliHead(headPt)

                case .mobility:
                    let fl = h * 0.84
                    bar(fl)
                    let open = CGFloat(phase)
                    let headPt = CGPoint(x: cx, y: fl - 104 + open * 12)
                    let shL = CGPoint(x: cx - 16, y: headPt.y + 15)
                    let shR = CGPoint(x: cx + 16, y: headPt.y + 15)
                    let hipL = CGPoint(x: cx - 10, y: headPt.y + 50)
                    let hipR = CGPoint(x: cx + 10, y: headPt.y + 50)
                    let armSpread = 18 + open * 24
                    let armY = shL.y - 10 - open * 20
                    muscleLimb(hipL, CGPoint(x: cx - 20 - open * 12, y: fl), w1: 6.5, w2: 4.5)
                    muscleLimb(hipR, CGPoint(x: cx + 20 + open * 12, y: fl), w1: 6.5, w2: 4.5)
                    torso(shL, shR, hipL, hipR)
                    muscleLimb(shL, CGPoint(x: cx - armSpread, y: armY), w1: 5.5, w2: 4.0)
                    muscleLimb(shR, CGPoint(x: cx + armSpread, y: armY), w1: 5.5, w2: 4.0, color: shorts)
                    caliHead(headPt)

                case .curl:
                    let fl = h * 0.86
                    bar(fl)
                    let sh = CGPoint(x: cx - 8, y: h * 0.34)
                    let hip = CGPoint(x: cx - 8, y: h * 0.58)
                    let elb = CGPoint(x: cx - 6, y: h * 0.54)
                    let angle = CGFloat(phase) * (.pi * 0.72)
                    let hand = CGPoint(x: elb.x + sin(angle) * 26, y: elb.y + cos(angle) * 26)
                    muscleLimb(CGPoint(x: cx - 8, y: fl), hip, w1: 5.0, w2: 7.5, color: shorts)
                    muscleLimb(hip, sh, w1: 9.0, w2: 11.0)
                    muscleLimb(sh, elb, w1: 6.0, w2: 5.0)
                    muscleLimb(elb, hand, w1: 5.0, w2: 4.0, color: shorts)
                    caliHead(CGPoint(x: sh.x, y: sh.y - 16))
                }
            }
        }
    }
}
