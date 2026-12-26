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
                    Text(m.rawValue).tag(m)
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
                        Text(selectedMuscle.rawValue)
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
                            Text(showingBack ? "Takaa" : "Edestä")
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
                                    Text(z.rawValue)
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
                ForEach(filtered) { ex in
                    exerciseRow(ex)
                }
            }
            .caliGlassCard()
        }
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
                                    .fill(CaliTheme.card2)
                                    .frame(height: 220)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: false), lineWidth: 0.9)
                                    )
                                VStack(spacing: 12) {
                                    Image(systemName: exercise.icon)
                                        .font(.system(size: 64, weight: .light))
                                        .foregroundStyle(CaliTheme.gold)
                                    Text(exercise.summary)
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 20)
                                }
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

// MARK: - Original OLED Geometric-Anatomical Body Silhouette

struct CaliBodySilhouetteView: View {
    let isBack: Bool
    let primaryZones: Set<MuscleZone>
    let secondaryZones: Set<MuscleZone>
    let onTapZone: ((MuscleZone) -> Void)?

    private struct ZonePlate {
        let zone: MuscleZone
        let rects: [CGRect] // Normalized 0..1 coordinates
        let cornerRatio: CGFloat
    }

    private var plates: [ZonePlate] {
        if !isBack {
            return [
                ZonePlate(zone: .deltoid, rects: [
                    CGRect(x: 0.16, y: 0.17, width: 0.12, height: 0.085),
                    CGRect(x: 0.72, y: 0.17, width: 0.12, height: 0.085)
                ], cornerRatio: 0.45),
                ZonePlate(zone: .chest, rects: [
                    CGRect(x: 0.30, y: 0.185, width: 0.19, height: 0.095),
                    CGRect(x: 0.51, y: 0.185, width: 0.19, height: 0.095)
                ], cornerRatio: 0.32),
                ZonePlate(zone: .biceps, rects: [
                    CGRect(x: 0.14, y: 0.265, width: 0.11, height: 0.115),
                    CGRect(x: 0.75, y: 0.265, width: 0.11, height: 0.115)
                ], cornerRatio: 0.45),
                ZonePlate(zone: .forearms, rects: [
                    CGRect(x: 0.11, y: 0.39, width: 0.10, height: 0.135),
                    CGRect(x: 0.79, y: 0.39, width: 0.10, height: 0.135)
                ], cornerRatio: 0.45),
                ZonePlate(zone: .abs, rects: [
                    CGRect(x: 0.39, y: 0.295, width: 0.22, height: 0.18)
                ], cornerRatio: 0.28),
                ZonePlate(zone: .obliques, rects: [
                    CGRect(x: 0.30, y: 0.305, width: 0.08, height: 0.155),
                    CGRect(x: 0.62, y: 0.305, width: 0.08, height: 0.155)
                ], cornerRatio: 0.40),
                ZonePlate(zone: .quads, rects: [
                    CGRect(x: 0.28, y: 0.515, width: 0.17, height: 0.215),
                    CGRect(x: 0.55, y: 0.515, width: 0.17, height: 0.215)
                ], cornerRatio: 0.38),
                ZonePlate(zone: .adductors, rects: [
                    CGRect(x: 0.44, y: 0.525, width: 0.055, height: 0.14),
                    CGRect(x: 0.505, y: 0.525, width: 0.055, height: 0.14)
                ], cornerRatio: 0.45),
                ZonePlate(zone: .tibialis, rects: [
                    CGRect(x: 0.30, y: 0.755, width: 0.13, height: 0.175),
                    CGRect(x: 0.57, y: 0.755, width: 0.13, height: 0.175)
                ], cornerRatio: 0.42)
            ]
        } else {
            return [
                ZonePlate(zone: .traps, rects: [
                    CGRect(x: 0.34, y: 0.145, width: 0.32, height: 0.085)
                ], cornerRatio: 0.38),
                ZonePlate(zone: .lats, rects: [
                    CGRect(x: 0.28, y: 0.235, width: 0.19, height: 0.145),
                    CGRect(x: 0.53, y: 0.235, width: 0.19, height: 0.145)
                ], cornerRatio: 0.34),
                ZonePlate(zone: .triceps, rects: [
                    CGRect(x: 0.14, y: 0.255, width: 0.11, height: 0.125),
                    CGRect(x: 0.75, y: 0.255, width: 0.11, height: 0.125)
                ], cornerRatio: 0.45),
                ZonePlate(zone: .lowerBack, rects: [
                    CGRect(x: 0.38, y: 0.385, width: 0.24, height: 0.095)
                ], cornerRatio: 0.34),
                ZonePlate(zone: .glutes, rects: [
                    CGRect(x: 0.29, y: 0.49, width: 0.20, height: 0.11),
                    CGRect(x: 0.51, y: 0.49, width: 0.20, height: 0.11)
                ], cornerRatio: 0.42),
                ZonePlate(zone: .hamstrings, rects: [
                    CGRect(x: 0.29, y: 0.61, width: 0.16, height: 0.145),
                    CGRect(x: 0.55, y: 0.61, width: 0.16, height: 0.145)
                ], cornerRatio: 0.38),
                ZonePlate(zone: .calves, rects: [
                    CGRect(x: 0.30, y: 0.765, width: 0.13, height: 0.165),
                    CGRect(x: 0.57, y: 0.765, width: 0.13, height: 0.165)
                ], cornerRatio: 0.44)
            ]
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            Canvas { ctx, size in
                // Head & neck (minimal geometric dark silhouette)
                let headRect = CGRect(x: size.width * 0.405, y: size.height * 0.025, width: size.width * 0.19, height: size.height * 0.098)
                let headPath = Path(roundedRect: headRect, cornerRadius: headRect.width * 0.48)
                ctx.fill(headPath, with: .color(Color(red: 0.09, green: 0.11, blue: 0.14)))
                ctx.stroke(headPath, with: .color(Color.white.opacity(0.16)), lineWidth: 1)

                let neckRect = CGRect(x: size.width * 0.445, y: size.height * 0.125, width: size.width * 0.11, height: size.height * 0.042)
                ctx.fill(Path(roundedRect: neckRect, cornerRadius: 4), with: .color(Color(red: 0.08, green: 0.10, blue: 0.13)))

                // Torso core frame backdrop
                let torsoRect = CGRect(x: size.width * 0.27, y: size.height * 0.165, width: size.width * 0.46, height: size.height * 0.34)
                let torsoPath = Path(roundedRect: torsoRect, cornerRadius: 22)
                ctx.fill(torsoPath, with: .color(Color(red: 0.06, green: 0.075, blue: 0.10)))
                ctx.stroke(torsoPath, with: .color(Color.white.opacity(0.08)), lineWidth: 0.8)

                // Muscle plates
                for plate in plates {
                    let isPrimary = primaryZones.contains(plate.zone)
                    let isSecondary = secondaryZones.contains(plate.zone)

                    let fill: Color = isPrimary
                        ? CaliTheme.gold.opacity(0.88)
                        : (isSecondary ? CaliTheme.todayBlue.opacity(0.75) : Color(red: 0.12, green: 0.145, blue: 0.19))

                    let stroke: Color = isPrimary
                        ? Color.white.opacity(0.65)
                        : (isSecondary ? CaliTheme.todayBlue.opacity(0.9) : Color.white.opacity(0.14))

                    for r in plate.rects {
                        let rect = CGRect(x: r.minX * size.width, y: r.minY * size.height, width: r.width * size.width, height: r.height * size.height)
                        let path = Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) * plate.cornerRatio)

                        if isPrimary || isSecondary {
                            ctx.drawLayer { layer in
                                layer.addFilter(.shadow(color: (isPrimary ? CaliTheme.gold : CaliTheme.todayBlue).opacity(0.55), radius: 8))
                                layer.fill(path, with: .color(fill))
                            }
                        } else {
                            ctx.fill(path, with: .color(fill))
                        }
                        ctx.stroke(path, with: .color(stroke), lineWidth: isPrimary ? 1.1 : 0.75)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { loc in
                guard let onTapZone else { return }
                let nx = loc.x / max(w, 1)
                let ny = loc.y / max(h, 1)
                for plate in plates {
                    for r in plate.rects {
                        if r.insetBy(dx: -0.03, dy: -0.02).contains(CGPoint(x: nx, y: ny)) {
                            onTapZone(plate.zone)
                            return
                        }
                    }
                }
            }
        }
    }
}
