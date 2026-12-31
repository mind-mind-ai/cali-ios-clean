import SwiftUI
import UIKit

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

    var poseAsset: String {
        switch self {
        case .all: "pose-atlas"
        case .core: "pose-lsit"
        case .arms: "pose-flex"
        case .back: "pose-workout"
        case .chest: "pose-push"
        case .shoulders: "pose-handstand"
        case .legs: "pose-legs"
        case .conditioning: "pose-power"
        case .mobility: "pose-stretch"
        }
    }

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

    var poseAsset: String {
        switch self {
        case .outdoor: "pose-handstand"
        case .home: "pose-push"
        case .gym: "pose-flex"
        case .routine: "pose-power"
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
    let poseAsset: String
    let isJumpRope: Bool
    let motionPresetId: String
    let namesByLang: [String: String]
    let cuesByLang: [String: String]
    let stepsByLang: [String: [String]]

    init(
        id: String,
        name: String,
        group: MuscleGroup,
        primary: [MuscleZone],
        secondary: [MuscleZone],
        packages: [WorkoutPackageKind],
        level: String,
        summary: String,
        steps: [String],
        tip: String,
        icon: String,
        poseAsset: String,
        isJumpRope: Bool = false,
        motionPresetId: String? = nil,
        namesByLang: [String: String] = [:],
        cuesByLang: [String: String] = [:],
        stepsByLang: [String: [String]] = [:]
    ) {
        self.id = id
        self.name = name
        self.group = group
        self.primary = primary
        self.secondary = secondary
        self.packages = packages
        self.level = level
        self.summary = summary
        self.steps = steps
        self.tip = tip
        self.icon = icon
        self.poseAsset = poseAsset
        self.isJumpRope = isJumpRope
        self.motionPresetId = motionPresetId ?? id
        self.namesByLang = namesByLang
        self.cuesByLang = cuesByLang
        self.stepsByLang = stepsByLang
    }

    func localizedName(_ lang: AppLanguage = LanguageManager.activeLanguage) -> String {
        if let v = namesByLang[lang.rawValue], !v.isEmpty { return v }
        if lang != .fi, let en = namesByLang["en"], !en.isEmpty, lang == .en { return en }
        return LanguageManager.translate(name, for: lang)
    }

    func localizedSummary(_ lang: AppLanguage = LanguageManager.activeLanguage) -> String {
        if let v = cuesByLang[lang.rawValue], !v.isEmpty { return v }
        return LanguageManager.translate(summary, for: lang)
    }

    func localizedSteps(_ lang: AppLanguage = LanguageManager.activeLanguage) -> [String] {
        if let v = stepsByLang[lang.rawValue], !v.isEmpty { return v }
        return steps.map { LanguageManager.translate($0, for: lang) }
    }

    func localizedTip(_ lang: AppLanguage = LanguageManager.activeLanguage) -> String {
        LanguageManager.translate(tip, for: lang)
    }

    func toCustom() -> CustomAtlasExercise {
        CustomAtlasExercise(
            id: id,
            name: name,
            groupRaw: group.rawValue,
            primaryRaws: primary.map(\.rawValue),
            secondaryRaws: secondary.map(\.rawValue),
            packageRaws: packages.map(\.rawValue),
            level: level,
            summary: summary,
            steps: steps,
            tip: tip,
            poseAsset: poseAsset,
            isJumpRope: isJumpRope,
            motionPresetId: motionPresetId
        )
    }

    static func fromCustom(_ c: CustomAtlasExercise, fallback: AtlasExercise?) -> AtlasExercise {
        let grp = MuscleGroup(rawValue: c.groupRaw) ?? fallback?.group ?? .conditioning
        let prim = c.primaryRaws.compactMap { MuscleZone(rawValue: $0) }
        let sec = c.secondaryRaws.compactMap { MuscleZone(rawValue: $0) }
        let pkgs = c.packageRaws.compactMap { WorkoutPackageKind(rawValue: $0) }
        return AtlasExercise(
            id: c.id,
            name: c.name,
            group: grp,
            primary: prim.isEmpty ? (fallback?.primary ?? [.abs]) : prim,
            secondary: sec,
            packages: pkgs.isEmpty ? (fallback?.packages ?? [.home]) : pkgs,
            level: c.level.isEmpty ? "Oma" : c.level,
            summary: c.summary,
            steps: c.steps,
            tip: c.tip,
            icon: fallback?.icon ?? "figure.strengthtraining.traditional",
            poseAsset: c.poseAsset.isEmpty ? grp.poseAsset : c.poseAsset,
            isJumpRope: c.isJumpRope,
            motionPresetId: c.motionPresetId.isEmpty ? c.id : c.motionPresetId
        )
    }
}

enum AtlasCatalog {
    static let exercises: [AtlasExercise] = builtInExercises + loadBundledCatalog()

    private struct BundledCatalogPayload: Decodable {
        let exercises: [BundledCatalogExercise]
    }

    private struct BundledCatalogExercise: Decodable {
        let id: String
        let name: String
        let names: [String: String]?
        let muscleGroup: String
        let primaryZone: String
        let secondaryMuscles: [String]
        let equipment: String
        let isSkill: Bool
        let isStretch: Bool
        let cue: String?
        let cues: [String: String]?
        let instructions: [String]?
        let steps: [String: [String]]?
        let motionPresetId: String?
    }

    private static func mapGroup(_ raw: String) -> MuscleGroup {
        switch raw.lowercased() {
        case "core": .core
        case "arms": .arms
        case "back": .back
        case "chest": .chest
        case "shoulders": .shoulders
        case "legs": .legs
        case "conditioning": .conditioning
        case "mobility": .mobility
        default: .core
        }
    }

    private static func mapZone(_ raw: String) -> MuscleZone? {
        switch raw.lowercased() {
        case "deltoid", "shoulders", "delts": .deltoid
        case "chest", "pectorals": .chest
        case "biceps": .biceps
        case "forearms": .forearms
        case "abs", "core", "hip flexors": .abs
        case "obliques", "serratus anterior": .obliques
        case "quads", "quadriceps": .quads
        case "adductors": .adductors
        case "tibialis", "shins": .tibialis
        case "traps", "upper back", "rhomboids": .traps
        case "lats", "latissimus dorsi": .lats
        case "triceps": .triceps
        case "lowerback", "lower back", "spine", "erector spinae": .lowerBack
        case "glutes": .glutes
        case "hamstrings": .hamstrings
        case "calves": .calves
        default: nil
        }
    }

    private static func iconFor(group: MuscleGroup, isSkill: Bool, isStretch: Bool) -> String {
        if isStretch { return "figure.flexibility" }
        if isSkill { return "figure.gymnastics" }
        switch group {
        case .core: return "figure.core.training"
        case .arms: return "figure.strengthtraining.functional"
        case .back: return "figure.climbing"
        case .chest: return "figure.strengthtraining.traditional"
        case .shoulders: return "figure.gymnastics"
        case .legs: return "figure.run"
        case .conditioning: return "figure.highintensity.intervaltraining"
        case .mobility: return "figure.flexibility"
        case .all: return "figure.strengthtraining.traditional"
        }
    }

    private static func loadBundledCatalog() -> [AtlasExercise] {
        guard let url = Bundle.main.url(forResource: "calisthenics-catalog", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(BundledCatalogPayload.self, from: data) else {
            return []
        }

        let existingIds = Set(builtInExercises.map { $0.id.lowercased() })
        return payload.exercises.compactMap { item in
            guard !existingIds.contains(item.id.lowercased()) else { return nil }
            let group = mapGroup(item.muscleGroup)
            let primary = [mapZone(item.primaryZone) ?? .abs]
            let secondary = Array(Set(item.secondaryMuscles.compactMap(mapZone))).filter { !primary.contains($0) }
            let packages: [WorkoutPackageKind] = item.equipment == "weighted"
                ? [.outdoor, .gym]
                : (item.isStretch ? [.home, .routine] : [.home, .outdoor])
            let level = item.isSkill ? "Skill" : (item.equipment == "weighted" ? "Lisäpaino" : (item.isStretch ? "Liikkuvuus" : "Perus"))
            let fallbackCue = item.cues?["fi"] ?? item.cue ?? ""
            let fallbackSteps = item.steps?["fi"] ?? ((item.instructions?.isEmpty == false) ? item.instructions! : [fallbackCue].filter { !$0.isEmpty })
            return AtlasExercise(
                id: item.id,
                name: item.names?["fi"] ?? item.name,
                group: group,
                primary: primary,
                secondary: secondary,
                packages: packages,
                level: level,
                summary: fallbackCue,
                steps: fallbackSteps,
                tip: item.equipment == "weighted" ? "Lisäpainoliike — pidä tekniikka puhtaana ennen kuorman nostoa." : "Pidä hallittu tempo ja puhdas liikerata.",
                icon: iconFor(group: group, isSkill: item.isSkill, isStretch: item.isStretch),
                poseAsset: group.poseAsset,
                motionPresetId: item.motionPresetId,
                namesByLang: item.names ?? [:],
                cuesByLang: item.cues ?? [:],
                stepsByLang: item.steps ?? [:]
            )
        }
    }

    private static let builtInExercises: [AtlasExercise] = [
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
            icon: "figure.climbing",
            poseAsset: "pose-workout"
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
            icon: "figure.core.training",
            poseAsset: "pose-push"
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
            icon: "figure.arms.open",
            poseAsset: "pose-handstand"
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
            icon: "figure.strengthtraining.functional",
            poseAsset: "pose-push"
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
            icon: "dumbbell.fill",
            poseAsset: "pose-flex"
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
            icon: "figure.rowing",
            poseAsset: "pose-workout"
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
            icon: "circle.grid.2x2.fill",
            poseAsset: "pose-lsit"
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
            icon: "figure.core.training",
            poseAsset: "pose-skills"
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
            icon: "figure.run",
            poseAsset: "pose-legs"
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
                "Asetu selinmakuulle jalat koukussa ja jalkapohjat tukevasti lattiassa.",
                "Työnnä lantio ylös suoraksi linjaksi pakaroita ja takareisiä puristaen.",
                "Pidä 1–2 s ylhäällä ja laske hallitusti alas (8–12 toistoa)."
            ],
            tip: "Pidä keskivartalo tiukkana äläkä yliojenna alaselkää.",
            icon: "figure.walk",
            poseAsset: "pose-legs"
        ),
        AtlasExercise(
            id: "burpee-sprint",
            name: "Intervallikunto (Burpee / Hypyt)",
            group: .conditioning,
            primary: [.quads, .chest],
            secondary: [.abs, .calves, .deltoid],
            packages: [.outdoor, .home, .routine],
            level: "Perus",
            summary: "Koko kehon räjähtävä sykkeennostaja ilman välineitä.",
            steps: [
                "Kyykisty, aseta kädet maahan ja hyppää lankkuasentoon.",
                "Tee punnerrus, vedä jalat takaisin käsien väliin.",
                "Ponnista räjähtävästi ylös kädet pään yläpuolelle."
            ],
            tip: "Tee 30 s työtä / 30 s lepoa × 6–8 kierrosta.",
            icon: "flame.fill",
            poseAsset: "pose-power"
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
                "Laskeudu syvään kyykkyyn tai sivukyykkyyn selkä pitkänä.",
                "Avaa rintaranka ja nosta kädet hallitusti ylös pään yläpuolelle.",
                "Hengitä syvään ulos ja vaihda puolta rauhallisesti."
            ],
            tip: "Tee 2 × 45 s ennen voimatreenejä tai palautuspäivänä.",
            icon: "figure.flexibility",
            poseAsset: "pose-stretch"
        ),
        // MARK: - Hyppynaru (Jump Rope) Exercises
        AtlasExercise(
            id: "jumprope-basic",
            name: "Hyppynaru — Perushyppy (Two-Foot)",
            group: .conditioning,
            primary: [.calves, .quads],
            secondary: [.forearms, .deltoid, .abs],
            packages: [.outdoor, .home, .routine],
            level: "Perus",
            summary: "Rytmikäs perushyppy päkiöillä — täydellinen lämmittelyyn ja peruskuntoon.",
            steps: [
                "Pidä kyynärpäät lähellä kylkiä ja ranteet hieman lantion edessä.",
                "Pyöritä narua pelkillä ranteilla ilman suurta olkapääliikettä.",
                "Hyppää kevyesti 2–3 cm maasta polvet pehmeinä ja laskeudu päkiöille."
            ],
            tip: "Tähtää tasaiseen 110–130 hyppyä/min rytmiin.",
            icon: "figure.jumprope",
            poseAsset: "pose-power",
            isJumpRope: true
        ),
        AtlasExercise(
            id: "jumprope-boxer",
            name: "Hyppynaru — Vuorojalka (Boxer Step)",
            group: .conditioning,
            primary: [.calves, .tibialis],
            secondary: [.quads, .forearms, .abs],
            packages: [.outdoor, .home, .routine],
            level: "Perus",
            summary: "Nyrkkeilijän taloudellinen painonsiirtohyppy pitkille 2–3 min erille.",
            steps: [
                "Siirrä paino kevyesti vuorotellen vasemmalta jalalta oikealle.",
                "Toinen jalka nousee vain muutaman sentin ja ottaa kevyen tuen.",
                "Pidä hartiat rentoina ja hengitys tasaisena koko erän ajan."
            ],
            tip: "Säästää pohkeita ja mahdollistaa 10–20 min yhtäjaksoisen hyppäämisen.",
            icon: "figure.jumprope",
            poseAsset: "pose-workout",
            isJumpRope: true
        ),
        AtlasExercise(
            id: "jumprope-highknees",
            name: "Hyppynaru — Korkeat polvet (High Knees)",
            group: .conditioning,
            primary: [.quads, .abs],
            secondary: [.calves, .glutes, .obliques],
            packages: [.outdoor, .home, .routine],
            level: "Keskitaso",
            summary: "Korkeasykkeinen juoksuhyppy, joka haastaa keskivartalon ja lonkankoukistajat.",
            steps: [
                "Juokse paikallaan nostaen polvet terävästi lantion tasolle.",
                "Pidä ylävartalo pystyssä ja keskivartalo jännitettynä.",
                "Pyöritä narua nopeammin rytmissä jalkojen kanssa (20–45 s spurtit)."
            ],
            tip: "Loistava HIIT-intervallin työosuuteen (esim. 40 s työ / 20 s lepo).",
            icon: "figure.jumprope",
            poseAsset: "pose-fire",
            isJumpRope: true
        ),
        AtlasExercise(
            id: "jumprope-crisscross",
            name: "Hyppynaru — Ristihyppy (Criss-Cross)",
            group: .conditioning,
            primary: [.deltoid, .calves],
            secondary: [.forearms, .chest, .abs],
            packages: [.outdoor, .home],
            level: "Keskitaso",
            summary: "Kehittää rytmitajua, koordinaatiota ja ylävartalon hallintaa.",
            steps: [
                "Aloita normaalilla perushypyllä tasaisessa rytmissä.",
                "Kun naru tulee pään yli, risti kyynärvarret vyötärön edessä.",
                "Hyppää silmukan läpi ja avaa kädet takaisin sivuille seuraavalla kierroksella."
            ],
            tip: "Vie kädet kunnolla vastakkaisten lonkkien ohi jotta silmukka pysyy leveänä.",
            icon: "figure.jumprope",
            poseAsset: "pose-skills",
            isJumpRope: true
        ),
        AtlasExercise(
            id: "jumprope-double",
            name: "Hyppynaru — Tuplahyppy (Double Under)",
            group: .conditioning,
            primary: [.calves, .glutes],
            secondary: [.quads, .forearms, .abs],
            packages: [.outdoor, .home, .routine],
            level: "Edistynyt",
            summary: "Räjähtävä ponnistus, jossa naru pyörähtää jalkojen alta kahdesti yhdellä hypyllä.",
            steps: [
                "Ponnista suoraan ylös hieman korkeammalle (vartalo suorana, älä koukista jalkoja taakse).",
                "Tee kaksi terävää, nopeaa rannepyöräytystä ilmassa.",
                "Laskeudu joustavasti päkiöille ja siirry heti seuraavaan hyppyyn."
            ],
            tip: "Harjoittele ensin 3 perushyppyä + 1 tuplahyppy -rytmillä.",
            icon: "figure.jumprope",
            poseAsset: "pose-power",
            isJumpRope: true
        )
    ]

    static var jumpRopeExercises: [AtlasExercise] {
        exercises.filter(\.isJumpRope)
    }
}

// MARK: - Dedicated Persistent Jump Rope Timer Controller

@MainActor
final class JumpRopeTimerController: ObservableObject {
    static let shared = JumpRopeTimerController()

    @Published var workSec: Int = 60
    @Published var restSec: Int = 30
    @Published var rounds: Int = 5

    @Published var currentRound: Int = 1
    @Published var isWorkPhase: Bool = true
    @Published var remaining: TimeInterval = 60
    @Published var isRunning: Bool = false
    @Published var completedWorkSec: Int = 0
    @Published var completedRounds: Int = 0
    @Published var finishedBanner: Bool = false

    private var endDate: Date?
    private var lastTickSec: Int = -1
    private var ticker: Timer?
    private var lastWorkAccDate: Date?

    private var soundKind: CalmSoundKind = .boxingBell
    private var soundVolume: Int = 80
    private var countdownTicks: Bool = true

    var estimatedJumps: Int {
        Int(Double(completedWorkSec) * 2.0) // ~120 jumps/min average
    }

    var progress: CGFloat {
        let total = Double(isWorkPhase ? max(1, workSec) : max(1, restSec))
        return CGFloat(max(0, min(1, remaining / total)))
    }

    func syncAudio(sound: CalmSoundKind, volume: Int, ticks: Bool) {
        soundKind = sound
        soundVolume = volume
        countdownTicks = ticks
    }

    func applyPreset(work: Int, rest: Int, rounds: Int) {
        stopInternal()
        self.workSec = max(10, min(1800, work))
        self.restSec = max(0, min(300, rest))
        self.rounds = max(1, min(30, rounds))
        reset()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func adjustWork(_ delta: Int) {
        workSec = max(10, min(1800, workSec + delta))
        if !isRunning && isWorkPhase { remaining = TimeInterval(workSec) }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func adjustRest(_ delta: Int) {
        restSec = max(0, min(300, restSec + delta))
        if !isRunning && !isWorkPhase { remaining = TimeInterval(restSec) }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func adjustRounds(_ delta: Int) {
        rounds = max(1, min(30, rounds + delta))
        if currentRound > rounds { currentRound = rounds }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func toggle(sound: CalmSoundKind, volume: Int, ticks: Bool) {
        syncAudio(sound: sound, volume: volume, ticks: ticks)
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    func start() {
        finishedBanner = false
        if remaining <= 0.2 {
            currentRound = 1
            isWorkPhase = true
            remaining = TimeInterval(workSec)
        }
        isRunning = true
        endDate = Date().addingTimeInterval(remaining)
        lastWorkAccDate = Date()
        lastTickSec = -1
        CalmSoundEngine.shared.setBackgroundKeepAlive(true)
        CalmSoundEngine.shared.play(soundKind, volume: soundVolume)
        schedulePhaseNotification()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        ensureTicker()
    }

    func pause() {
        if let end = endDate {
            remaining = max(0, end.timeIntervalSinceNow)
        }
        accumulateWorkDelta()
        stopInternal()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func reset() {
        stopInternal()
        currentRound = 1
        isWorkPhase = true
        remaining = TimeInterval(workSec)
        completedWorkSec = 0
        completedRounds = 0
        finishedBanner = false
    }

    private func stopInternal() {
        isRunning = false
        endDate = nil
        lastWorkAccDate = nil
        lastTickSec = -1
        ticker?.invalidate()
        ticker = nil
        NotificationManager.shared.cancelTimerNotification(id: "jumprope-phase")
        CalmSoundEngine.shared.setBackgroundKeepAlive(false)
    }

    private func schedulePhaseNotification() {
        let title = isWorkPhase ? "CALI · Hyppynaru erä valmis!" : "CALI · Lepo ohi — hyppää!"
        let body = isWorkPhase
            ? (currentRound >= rounds ? "Kaikki \(rounds) erää suoritettu!" : "Tauko \(TimerController.fmtSecShort(restSec)), sitten erä \(currentRound + 1)/\(rounds).")
            : "Erä \(currentRound)/\(rounds) käyntiin!"
        NotificationManager.shared.scheduleTimerNotification(
            id: "jumprope-phase",
            title: title,
            body: body,
            seconds: max(1, remaining),
            soundKind: soundKind
        )
    }

    private func ensureTicker() {
        ticker?.invalidate()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        ticker = t
    }

    private func accumulateWorkDelta() {
        guard isRunning, isWorkPhase, let prev = lastWorkAccDate else { return }
        let now = Date()
        let diff = Int(now.timeIntervalSince(prev))
        if diff >= 1 {
            completedWorkSec += diff
            lastWorkAccDate = prev.addingTimeInterval(TimeInterval(diff))
        }
    }

    private func tick() {
        guard isRunning, let end = endDate else { return }
        accumulateWorkDelta()
        let rem = end.timeIntervalSinceNow
        if rem > 0 {
            remaining = rem
            let whole = Int(ceil(rem))
            if countdownTicks && whole >= 1 && whole <= 3 && whole != lastTickSec {
                lastTickSec = whole
                CalmSoundEngine.shared.playTick(kind: soundKind, volume: soundVolume)
            }
            return
        }

        // Phase finished
        CalmSoundEngine.shared.play(soundKind, volume: soundVolume)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        if isWorkPhase {
            completedRounds = max(completedRounds, currentRound)
            if currentRound >= rounds {
                remaining = 0
                finishedBanner = true
                stopInternal()
                return
            }
            if restSec > 0 {
                isWorkPhase = false
                remaining = TimeInterval(restSec)
            } else {
                currentRound += 1
                isWorkPhase = true
                remaining = TimeInterval(workSec)
            }
        } else {
            currentRound += 1
            isWorkPhase = true
            remaining = TimeInterval(workSec)
        }
        endDate = Date().addingTimeInterval(remaining)
        lastWorkAccDate = Date()
        lastTickSec = -1
        schedulePhaseNotification()
    }
}

// MARK: - Main Muscle Atlas View (Integrated inside Kuvat tab)

enum AtlasMode: String, CaseIterable {
    case map = "Lihas"
    case groups = "Ryhmät"
    case jumpRope = "Hyppynaru"
    case packages = "Ohjelmat"
}

struct MuscleAtlasView: View {
    @EnvironmentObject var store: CaliStore
    @EnvironmentObject var guided: GuidedWorkoutController
    @EnvironmentObject var timer: TimerController
    @ObservedObject private var jrTimer = JumpRopeTimerController.shared
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @ObservedObject private var navBridge = CaliNavigationBridge.shared
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isRegular: Bool { sizeClass == .regular }

    @State private var mode: AtlasMode = .map
    @State private var showingBack = false
    @State private var selectedMuscle: MuscleZone = .deltoid
    @State private var selectedGroup: MuscleGroup = .all
    @State private var selectedPackage: WorkoutPackageKind = .outdoor
    @State private var activeExercise: AtlasExercise?
    @State private var editingExercise: AtlasExercise?
    @State private var showCreateExercise = false
    @State private var showHiddenExercises = false
    @State private var jumpRopeSavedMsg: String = ""

    private var visibleExercises: [AtlasExercise] {
        personal.resolvedExercises(includeHidden: false)
    }

    private var visibleJumpRopeExercises: [AtlasExercise] {
        visibleExercises.filter(\.isJumpRope)
    }

    private func atlasModeMeta(_ m: AtlasMode) -> (icon: String, subtitle: String, accent: Color) {
        switch m {
        case .map:
            return ("figure.strengthtraining.traditional", lang.t("Kartta"), CaliTheme.todayBlue)
        case .groups:
            return ("square.grid.2x2.fill", lang.t("Lihasryhmät"), CaliTheme.fg)
        case .jumpRope:
            return ("figure.jumprope", lang.t("Ajastin & tekniikat"), CaliTheme.doneCircle)
        case .packages:
            return ("list.bullet.rectangle.portrait", lang.t("Ulko · Koti · Sali"), CaliTheme.gold)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                HStack {
                    Text(lang.t("VALITSE HARJOITUSNÄKYMÄ"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showCreateExercise = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(lang.t("Lisää oma liike"))
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(CaliTheme.gold)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(CaliTheme.gold.opacity(0.14))
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(CaliTheme.gold.opacity(0.45), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(AtlasMode.allCases, id: \.self) { m in
                        let meta = atlasModeMeta(m)
                        let active = mode == m
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.easeInOut(duration: 0.18)) {
                                mode = m
                            }
                        } label: {
                            HStack(spacing: 9) {
                                Image(systemName: meta.icon)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(active ? meta.accent : meta.accent.opacity(0.75))
                                    .frame(width: 28, height: 28)
                                    .background(meta.accent.opacity(active ? 0.22 : 0.10))
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(lang.t(m.rawValue))
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(active ? CaliTheme.fgStrong : CaliTheme.fg)
                                        .lineLimit(1)
                                    Text(meta.subtitle)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(CaliTheme.fgDim)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 9)
                            .background(active ? meta.accent.opacity(0.14) : CaliTheme.card2)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(active ? meta.accent.opacity(0.65) : CaliTheme.border, lineWidth: active ? 1.2 : 0.85)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .onAppear {
                if let target = navBridge.pendingAtlasMode {
                    mode = target
                    navBridge.pendingAtlasMode = nil
                }
            }
            .onChange(of: navBridge.pendingAtlasMode) { _, target in
                if let target {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        mode = target
                    }
                    navBridge.pendingAtlasMode = nil
                }
            }

            switch mode {
            case .map:
                interactiveMapPane
            case .groups:
                groupsPane
            case .jumpRope:
                jumpRopePane
            case .packages:
                packagesPane
            }

            if !personal.prefs.hiddenExerciseIds.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showHiddenExercises.toggle() }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "eye.slash")
                                .font(.caption)
                                .foregroundStyle(CaliTheme.fgDim)
                            Text("\(lang.t("Piilotetut liikkeet")) (\(personal.prefs.hiddenExerciseIds.count))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgDim)
                            Spacer()
                            Image(systemName: showHiddenExercises ? "chevron.up" : "chevron.down")
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                    .buttonStyle(.plain)

                    if showHiddenExercises {
                        let allEx = personal.resolvedExercises(includeHidden: true)
                        ForEach(personal.prefs.hiddenExerciseIds, id: \.self) { exId in
                            let exName = allEx.first(where: { $0.id == exId })?.name ?? exId
                            HStack {
                                Text(exName)
                                    .font(.caption)
                                    .foregroundStyle(CaliTheme.fg)
                                Spacer()
                                Button(L("Näytä")) {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    personal.unhideExercise(exId)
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
        .sheet(item: $activeExercise) { ex in
            ExerciseDetailSheet(
                exercise: ex,
                onOpenJumpRopeTimer: {
                    activeExercise = nil
                    timer.applyIntervalPreset(work: jrTimer.workSec, rest: max(5, jrTimer.restSec), rounds: jrTimer.rounds)
                    CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .interval
                    timer.mode = .interval
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                        NotificationCenter.default.post(name: Notification.Name("caliOpenIntervalTab"), object: nil)
                    }
                },
                onEdit: {
                    activeExercise = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        editingExercise = ex
                    }
                },
                onHide: {
                    personal.hideExercise(ex.id)
                    activeExercise = nil
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingExercise) { ex in
            AtlasExerciseEditorSheet(existing: ex, defaultJumpRope: mode == .jumpRope)
        }
        .sheet(isPresented: $showCreateExercise) {
            AtlasExerciseEditorSheet(existing: nil, defaultJumpRope: mode == .jumpRope)
        }
    }

    // MARK: - 1. Interactive Body Map

    private var interactiveMapPane: some View {
        let zones = showingBack ? MuscleZone.backZones : MuscleZone.frontZones
        let matched = visibleExercises.filter {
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

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(lang.t("Harjoitukset")) · \(lang.t(selectedMuscle.rawValue))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(matched.count) \(lang.t("kpl"))")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }

                if matched.isEmpty {
                    Text(L("Ei vielä suoria harjoituksia tälle lihakselle."))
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
            ? visibleExercises
            : visibleExercises.filter { $0.group == selectedGroup }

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
                                Image(g.poseAsset)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 18, height: 18)
                                Text(lang.t(g.rawValue))
                                    .font(.caption.weight(isSel ? .bold : .medium))
                            }
                            .foregroundStyle(isSel ? .black : CaliTheme.fg)
                            .padding(.horizontal, 11).padding(.vertical, 7)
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

    // MARK: - 3. Dedicated Hyppynaru (Jump Rope) Pane with Built-in Timer

    private var jumpRopePane: some View {
        let phaseAccent = jrTimer.isWorkPhase ? CaliTheme.doneCircle : CaliTheme.todayBlue

        return VStack(spacing: 12) {
            // Live Jump Rope Timer Card
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("HYPPYNARU · AJASTIN"))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)
                        Text(jrTimer.finishedBanner
                             ? "Hyppynaru suoritettu! 🔥"
                             : (jrTimer.isWorkPhase ? "HYPPY · Erä \(jrTimer.currentRound) / \(jrTimer.rounds)" : "LEPO · Seuraava erä \(jrTimer.currentRound + 1) / \(jrTimer.rounds)"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(jrTimer.finishedBanner ? CaliTheme.gold : phaseAccent)
                        Text("\(lang.t("Arvio")): ~\(jrTimer.estimatedJumps) \(lang.t("hyppyä")) · \(lang.t("työ")) \(TimerController.fmtSecShort(jrTimer.completedWorkSec))")
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                    Image("pose-power")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 52, height: 56)
                }

                // Compact OLED circular ring clock
                ZStack {
                    Circle()
                        .fill(CaliTheme.card2.opacity(0.45))
                        .frame(width: 172, height: 172)
                    Circle()
                        .stroke(Color(red: 0.10, green: 0.11, blue: 0.15), lineWidth: 9)
                    Circle()
                        .trim(from: 0, to: jrTimer.progress)
                        .stroke(phaseAccent, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: phaseAccent.opacity(jrTimer.isRunning ? 0.38 : 0.12), radius: 8)
                        .animation(.linear(duration: 0.09), value: jrTimer.progress)

                    VStack(spacing: 4) {
                        Text(TimerController.formatClock(jrTimer.remaining, tenths: false))
                            .font(.system(size: 40, weight: .light, design: .rounded).monospacedDigit())
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text(jrTimer.isWorkPhase ? "HYPPY" : "LEPO")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(phaseAccent)
                    }
                }
                .frame(width: 180, height: 180)

                // Start / Pause + Reset buttons
                HStack(spacing: 24) {
                    Button { jrTimer.reset() } label: {
                        Text(lang.t("Nollaa"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(width: 72, height: 42)
                            .background(CaliTheme.card2)
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(CaliTheme.glassRim(strong: false), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)

                    Button {
                        jrTimer.toggle(sound: timer.sound, volume: timer.volume, ticks: timer.countdownTicks)
                    } label: {
                        let btnAccent = jrTimer.isRunning ? CaliTheme.gold : CaliTheme.doneCircle
                        Text(jrTimer.isRunning ? lang.t("Tauko") : lang.t("Aloita"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(jrTimer.isRunning ? CaliTheme.gold : CaliTheme.doneCircle)
                            .frame(width: 112, height: 42)
                            .background(btnAccent.opacity(0.20))
                            .clipShape(Capsule())
                            .overlay(Capsule().strokeBorder(CaliTheme.glassRim(accent: btnAccent, strong: true), lineWidth: 1.1))
                    }
                    .buttonStyle(.plain)
                }

                // Quick Jump Rope Presets
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        jrPresetChip("Lämmittely 3×1m", work: 60, rest: 30, rounds: 3)
                        jrPresetChip("Perus 5×2m", work: 120, rest: 45, rounds: 5)
                        jrPresetChip("Nyrkkeily 6×3m", work: 180, rest: 60, rounds: 6)
                        jrPresetChip("HIIT 8×40s", work: 40, rest: 20, rounds: 8)
                        jrPresetChip("Vapaa 10m", work: 600, rest: 0, rounds: 1)
                    }
                }

                // Fine-tune Work / Rest / Rounds
                HStack(spacing: 8) {
                    jrStepperBox(title: "TYÖ", value: TimerController.fmtSecShort(jrTimer.workSec), onMinus: { jrTimer.adjustWork(-15) }, onPlus: { jrTimer.adjustWork(15) })
                    jrStepperBox(title: "LEPO", value: jrTimer.restSec == 0 ? "Ei" : TimerController.fmtSecShort(jrTimer.restSec), onMinus: { jrTimer.adjustRest(-15) }, onPlus: { jrTimer.adjustRest(15) })
                    jrStepperBox(title: "ERÄT", value: "\(jrTimer.rounds)", onMinus: { jrTimer.adjustRounds(-1) }, onPlus: { jrTimer.adjustRounds(1) })
                }

                // Calendar Log + Open in Big Timer
                HStack(spacing: 8) {
                    Button {
                        logJumpRopeToCalendar()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "calendar.badge.plus")
                                .font(.caption.weight(.bold))
                            Text(L("Kirjaa kalenteriin"))
                                .font(.caption.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CaliPillButtonStyle(primary: true))

                    Button {
                        timer.applyIntervalPreset(work: jrTimer.workSec, rest: max(5, jrTimer.restSec), rounds: jrTimer.rounds)
                        CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .interval
                        timer.mode = .interval
                        NotificationCenter.default.post(name: Notification.Name("caliOpenIntervalTab"), object: nil)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "timer")
                                .font(.caption.weight(.semibold))
                            Text(L("Iso ajastin"))
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CaliPillButtonStyle())
                }

                if !jumpRopeSavedMsg.isEmpty {
                    Text(jumpRopeSavedMsg)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.doneCircle)
                }
            }
            .caliGlassCard(accent: jrTimer.isRunning ? phaseAccent : CaliTheme.gold, strong: true)

            // Jump Rope Movements List
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L("Hyppynaruliikkeet & tekniikat"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(visibleJumpRopeExercises.count) \(lang.t("kpl"))")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }

                Button {
                    startGuidedFromAtlas(title: "Hyppynaru · Kunto & Rytmi", exercises: visibleJumpRopeExercises)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill").font(.caption.weight(.bold))
                        Text(L("Aloita ohjattu hyppynarutreeni"))
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("\(visibleJumpRopeExercises.count) \(lang.t("liikettä"))")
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

                ForEach(visibleJumpRopeExercises) { ex in
                    exerciseRow(ex)
                }
            }
            .caliGlassCard()
        }
    }

    private func jrPresetChip(_ title: String, work: Int, rest: Int, rounds: Int) -> some View {
        let isSel = jrTimer.workSec == work && jrTimer.restSec == rest && jrTimer.rounds == rounds
        return Button(title) {
            jrTimer.applyPreset(work: work, rest: rest, rounds: rounds)
        }
        .font(.caption2.weight(isSel ? .bold : .semibold))
        .foregroundStyle(isSel ? .black : CaliTheme.fg)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(isSel ? CaliTheme.gold : CaliTheme.card2)
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(isSel ? CaliTheme.gold : CaliTheme.border, lineWidth: 0.8))
        .buttonStyle(.plain)
    }

    private func jrStepperBox(title: String, value: String, onMinus: @escaping () -> Void, onPlus: @escaping () -> Void) -> some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)
            HStack(spacing: 6) {
                Button("−", action: onMinus)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(width: 24, height: 24)
                    .background(CaliTheme.card)
                    .clipShape(Circle())
                Text(value)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(CaliTheme.fgStrong)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Button("+", action: onPlus)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(width: 24, height: 24)
                    .background(CaliTheme.card)
                    .clipShape(Circle())
            }
        }
        .padding(.vertical, 7).padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(CaliTheme.card2)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 0.7))
    }

    private func logJumpRopeToCalendar() {
        let todayKey = CaliDate.iso(Date())
        let workTotal = jrTimer.completedWorkSec > 0 ? jrTimer.completedWorkSec : (jrTimer.workSec * jrTimer.rounds)
        let rDone = jrTimer.completedRounds > 0 ? jrTimer.completedRounds : jrTimer.rounds
        let jumps = Int(Double(workTotal) * 2.0)
        let summaryLine = "Hyppynaru: \(rDone) erää · \(TimerController.fmtSecShort(workTotal)) (~\(jumps) hyppyä)"

        store.mutate { s in
            if var existing = s.days[todayKey] {
                if existing.note.isEmpty {
                    existing.note = summaryLine
                } else if !existing.note.contains("Hyppynaru:") {
                    existing.note += "\n" + summaryLine
                } else {
                    existing.note = summaryLine
                }
                s.days[todayKey] = existing
            } else {
                s.days[todayKey] = DayEntry(
                    type: WorkoutType.full.rawValue,
                    note: summaryLine,
                    pr: false,
                    customTitle: "Hyppynaru",
                    isFreestyle: true
                )
            }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        jumpRopeSavedMsg = "✓ Tallennettu tänään kalenteriin (\(TimerController.fmtSecShort(workTotal)))"
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            jumpRopeSavedMsg = ""
        }
    }

    // MARK: - 4. Workout Packages Pane (Ulko / Koti / Sali / Rutiinit)

    private var packagesPane: some View {
        let filtered = visibleExercises.filter { $0.packages.contains(selectedPackage) }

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
                        HStack(alignment: .center, spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 5) {
                                    Text(lang.t(pkg.rawValue))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(CaliTheme.fgStrong)
                                    if isSel {
                                        Circle().fill(pkg.accent).frame(width: 6, height: 6)
                                    }
                                }
                                Text(pkg.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 2)
                            Image(pkg.poseAsset)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 42, height: 48)
                        }
                        .padding(11)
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
                    Text("\(lang.t(selectedPackage.rawValue)) · \(lang.t("Harjoitukset"))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(filtered.count) \(lang.t("kpl"))")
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
            let isTimed = ex.isJumpRope || ex.id == "lsit" || ex.name.lowercased().contains("pito") || ex.name.lowercased().contains("lankku")
            return WorkoutExercise(
                id: "atlas_\(ex.id)",
                name: ex.localizedName(lang.current),
                muscles: ex.primary.map { lang.t($0.rawValue) }.joined(separator: ", "),
                phase: "main",
                sets: 3,
                target: ex.isJumpRope ? "1:00" : (isTimed ? "30–45 s" : "8–12"),
                holdSeconds: ex.isJumpRope ? 60 : (isTimed ? 35 : 0),
                restSeconds: ex.isJumpRope ? 30 : 75,
                cue: ex.localizedSteps(lang.current).first ?? ex.localizedSummary(lang.current)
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
        CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .guided
        NotificationCenter.default.post(name: Notification.Name("caliOpenGuidedTab"), object: nil)
    }

    private func exerciseRow(_ ex: AtlasExercise) -> some View {
        HStack(spacing: 10) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                activeExercise = ex
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [CaliTheme.gold.opacity(0.16), Color(white: 0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 44, height: 44)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(CaliTheme.gold.opacity(0.32), lineWidth: 0.8)
                            )
                        Image(systemName: ex.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(CaliTheme.gold)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(ex.localizedName(lang.current))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .lineLimit(1)
                        Text(ex.primary.map { lang.t($0.rawValue) }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(lang.t(ex.level))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CaliTheme.fg)
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(CaliTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(CaliTheme.border, lineWidth: 0.7))
                    if !personal.prefs.quickHideControls {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                }
                .padding(.vertical, 5)
            }
            .buttonStyle(.plain)

            if personal.prefs.quickHideControls {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    editingExercise = ex
                } label: {
                    Image(systemName: "pencil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.gold)
                        .frame(width: 28, height: 28)
                        .background(CaliTheme.card2)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { personal.hideExercise(ex.id) }
                } label: {
                    Image(systemName: "eye.slash")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgDim)
                        .frame(width: 28, height: 28)
                        .background(CaliTheme.card2)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .contextMenu {
            Button {
                editingExercise = ex
            } label: {
                Label(L("Muokkaa liikettä"), systemImage: "pencil")
            }
            Button(role: .destructive) {
                withAnimation { personal.hideExercise(ex.id) }
            } label: {
                Label(L("Piilota liike"), systemImage: "eye.slash")
            }
        }
    }
}

// MARK: - Exercise Detail Sheet (Lihas / Liike / Ohje)

private enum ExerciseDetailTab: String, CaseIterable {
    case visual = "Liike"
    case muscle = "Lihas"
    case guide = "Ohje"
}

struct ExerciseDetailSheet: View {
    let exercise: AtlasExercise
    var onOpenJumpRopeTimer: (() -> Void)? = nil
    var onEdit: (() -> Void)? = nil
    var onHide: (() -> Void)? = nil
    @ObservedObject private var personal = PersonalizationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var tab: ExerciseDetailTab = .visual

    private var liveExercise: AtlasExercise {
        personal.resolvedExercises(includeHidden: true).first(where: { $0.id == exercise.id }) ?? exercise
    }

    var body: some View {
        let exercise = liveExercise
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Text(exercise.localizedName(lang.current))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .multilineTextAlignment(.center)
                        Text("\(lang.t(exercise.group.rawValue)) · \(lang.t(exercise.level))")
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                    }

                    Picker(lang.t("Osio"), selection: $tab) {
                        ForEach(ExerciseDetailTab.allCases, id: \.self) { t in
                            Text(lang.t(t.rawValue)).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch tab {
                    case .visual:
                        VStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color.black)
                                    .frame(height: 270)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: false), lineWidth: 0.9)
                                    )
                                VStack(spacing: 8) {
                                    ExerciseMotionView(exercise: exercise)
                                        .frame(height: 196)
                                    Text(exercise.localizedSummary(lang.current))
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
                                        Text(L(pkg.rawValue)).font(.caption2.weight(.semibold))
                                    }
                                    .foregroundStyle(pkg.accent)
                                    .padding(.horizontal, 10).padding(.vertical, 5)
                                    .background(pkg.accent.opacity(0.12))
                                    .clipShape(Capsule())
                                }
                                Spacer()
                                if exercise.isJumpRope, let onOpen = onOpenJumpRopeTimer {
                                    Button {
                                        onOpen()
                                    } label: {
                                        Label(L("Ajastin"), systemImage: "timer")
                                            .font(.caption2.weight(.bold))
                                    }
                                    .buttonStyle(CaliPillButtonStyle(primary: true))
                                }
                            }
                        }
                        .caliGlassCard()

                    case .muscle:
                        VStack(spacing: 12) {
                            HStack(spacing: 14) {
                                VStack(spacing: 6) {
                                    Text(L("Edestä"))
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
                                    Text(L("Takaa"))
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

                            HStack(spacing: 16) {
                                HStack(spacing: 6) {
                                    Circle().fill(CaliTheme.gold).frame(width: 8, height: 8)
                                    Text("\(L("Päälihas")): \(exercise.primary.map { L($0.rawValue) }.joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgStrong)
                                }
                            }
                            if !exercise.secondary.isEmpty {
                                HStack(spacing: 6) {
                                    Circle().fill(CaliTheme.todayBlue).frame(width: 8, height: 8)
                                    Text("\(L("Tukilihakset")): \(exercise.secondary.map { L($0.rawValue) }.joined(separator: ", "))")
                                        .font(.caption)
                                        .foregroundStyle(CaliTheme.fgDim)
                                }
                            }
                        }
                        .caliGlassCard(strong: true)

                    case .guide:
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(CaliTheme.gold.opacity(0.14))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: exercise.icon)
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundStyle(CaliTheme.gold)
                                }
                                Text(exercise.localizedSummary(lang.current))
                                    .font(.subheadline)
                                    .foregroundStyle(CaliTheme.fgStrong)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text(lang.t("Suoritus"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(CaliTheme.gold)
                                ForEach(Array(exercise.localizedSteps(lang.current).enumerated()), id: \.offset) { idx, step in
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
                                Text(exercise.localizedTip(lang.current))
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
                ToolbarItemGroup(placement: .topBarLeading) {
                    if let onEdit {
                        Button {
                            onEdit()
                        } label: {
                            Label(L("Muokkaa"), systemImage: "pencil")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(CaliTheme.fgStrong)
                    }
                    if let onHide {
                        Button {
                            onHide()
                        } label: {
                            Label(L("Piilota"), systemImage: "eye.slash")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(CaliTheme.fgDim)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Valmis")) { dismiss() }
                        .foregroundStyle(CaliTheme.gold)
                }
            }
        }
    }
}

// MARK: - Custom / Built-in Exercise Editor Sheet

struct AtlasExerciseEditorSheet: View {
    let existing: AtlasExercise?
    var defaultJumpRope: Bool = false

    @ObservedObject private var personal = PersonalizationManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var group: MuscleGroup = .conditioning
    @State private var primaryZone: MuscleZone = .chest
    @State private var level: String = "Oma"
    @State private var summary: String = ""
    @State private var stepsText: String = ""
    @State private var tip: String = ""
    @State private var isJumpRope: Bool = false
    @State private var motionPresetId: String = "pushup"
    @State private var selectedPackages: Set<WorkoutPackageKind> = [.home]

    private let motionPresets: [(String, String)] = [
        ("pullup", "Leuanveto"),
        ("dip", "Nojapuudippi"),
        ("pushup", "Punnerrus"),
        ("pike-pushup", "Pike-punnerrus"),
        ("ring-row", "Rengassoutu"),
        ("hammer-curl", "Hauiskääntö"),
        ("lsit", "L-Sit"),
        ("hanging-leg-raise", "Jalannosto"),
        ("pistol-squat", "Kyykky / Pistooli"),
        ("nordic-curl", "Lantionnosto"),
        ("burpee-sprint", "Burpee"),
        ("shoulder-mobility", "Liikkuvuus"),
        ("jumprope-basic", "Hyppynaru (Perus)"),
        ("jumprope-boxer", "Hyppynaru (Boxer)"),
        ("jumprope-highknees", "Hyppynaru (Polvet)"),
        ("jumprope-crisscross", "Hyppynaru (Ristiin)"),
        ("jumprope-double", "Hyppynaru (Tupla)")
    ]

    private var isBuiltIn: Bool {
        guard let ex = existing else { return false }
        return AtlasCatalog.exercises.contains { $0.id == ex.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Perustiedot")) {
                    TextField(L("Liikkeen nimi"), text: $name)
                    Picker(L("Lihasryhmä"), selection: $group) {
                        ForEach(MuscleGroup.allCases.filter { $0 != .all }) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }
                    Picker(L("Päälihas"), selection: $primaryZone) {
                        ForEach(MuscleZone.allCases) { z in
                            Text(z.rawValue).tag(z)
                        }
                    }
                    TextField("Taso (esim. Perus / Oma)", text: $level)
                    Toggle(L("Hyppynaru-osioon"), isOn: $isJumpRope)
                        .tint(CaliTheme.gold)
                }

                Section(L("Liikeanimaatio")) {
                    Picker(L("Animaation malli"), selection: $motionPresetId) {
                        ForEach(motionPresets, id: \.0) { item in
                            Text(item.1).tag(item.0)
                        }
                    }
                }

                Section(L("Treenipaikat")) {
                    HStack(spacing: 8) {
                        ForEach(WorkoutPackageKind.allCases) { pkg in
                            let on = selectedPackages.contains(pkg)
                            Button(pkg.rawValue) {
                                if on { selectedPackages.remove(pkg) } else { selectedPackages.insert(pkg) }
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(on ? .black : CaliTheme.fg)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(on ? CaliTheme.gold : CaliTheme.card2)
                            .clipShape(Capsule())
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section(L("Kuvaus & suoritusohjeet")) {
                    TextField(L("Lyhyt kuvaus"), text: $summary, axis: .vertical)
                        .lineLimit(2...4)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Suoritusvaiheet (yksi per rivi)"))
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                        TextEditor(text: $stepsText)
                            .frame(minHeight: 86)
                    }
                    TextField(L("Tekniikkavinkki"), text: $tip, axis: .vertical)
                        .lineLimit(2...4)
                }

                if let ex = existing {
                    Section {
                        if isBuiltIn && personal.isOverriddenBuiltIn(ex.id) {
                            Button(L("Palauta alkuperäiseksi")) {
                                personal.resetBuiltInExercise(ex.id)
                                dismiss()
                            }
                            .foregroundStyle(CaliTheme.todayBlue)
                        }
                        if isBuiltIn {
                            Button(L("Piilota liike"), role: .destructive) {
                                personal.hideExercise(ex.id)
                                dismiss()
                            }
                        } else {
                            Button(L("Poista oma liike"), role: .destructive) {
                                personal.deleteCustomExercise(ex.id)
                                dismiss()
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle(existing == nil ? L("Uusi oma liike") : L("Muokkaa liikettä"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L("Peruuta")) { dismiss() }
                        .foregroundStyle(CaliTheme.fgDim)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("Tallenna")) { save() }
                        .fontWeight(.bold)
                        .foregroundStyle(CaliTheme.gold)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { loadDraft() }
        }
        .preferredColorScheme(.dark)
    }

    private func loadDraft() {
        if let ex = existing {
            name = ex.name
            group = ex.group == .all ? .conditioning : ex.group
            primaryZone = ex.primary.first ?? .chest
            level = ex.level
            summary = ex.summary
            stepsText = ex.steps.joined(separator: "\n")
            tip = ex.tip
            isJumpRope = ex.isJumpRope
            motionPresetId = ex.motionPresetId
            selectedPackages = Set(ex.packages)
        } else {
            isJumpRope = defaultJumpRope
            group = defaultJumpRope ? .conditioning : .chest
            primaryZone = defaultJumpRope ? .calves : .chest
            motionPresetId = defaultJumpRope ? "jumprope-basic" : "pushup"
            selectedPackages = defaultJumpRope ? [.outdoor, .home, .routine] : [.home]
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let steps = stepsText
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let id = existing?.id ?? "custom-ex-\(Int(Date().timeIntervalSince1970))"
        let pkgs = selectedPackages.isEmpty ? [WorkoutPackageKind.home] : Array(selectedPackages)
        let custom = CustomAtlasExercise(
            id: id,
            name: trimmed,
            groupRaw: group.rawValue,
            primaryRaws: [primaryZone.rawValue],
            secondaryRaws: existing?.secondary.map(\.rawValue) ?? [],
            packageRaws: pkgs.map(\.rawValue),
            level: level.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Oma" : level,
            summary: summary.trimmingCharacters(in: .whitespacesAndNewlines),
            steps: steps.isEmpty ? ["Suorita liike hallitulla tekniikalla."] : steps,
            tip: tip.trimmingCharacters(in: .whitespacesAndNewlines),
            poseAsset: existing?.poseAsset ?? group.poseAsset,
            isJumpRope: isJumpRope,
            motionPresetId: motionPresetId
        )
        personal.saveExercise(custom, isBuiltIn: isBuiltIn)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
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

            ZStack {
                Image(isBack ? "body-back" : "body-front")
                    .resizable()
                    .scaledToFit()
                    .frame(width: w, height: h)

                Canvas { ctx, size in
                    for region in regions {
                        let isPrimary = primaryZones.contains(region.zone)
                        let isSecondary = secondaryZones.contains(region.zone)
                        guard isPrimary || isSecondary else { continue }
                        let path = region.buildPath(size)

                        if isPrimary {
                            ctx.drawLayer { layer in
                                layer.addFilter(.shadow(color: CaliTheme.gold.opacity(0.75), radius: 9))
                                layer.fill(path, with: .color(CaliTheme.gold.opacity(0.62)))
                            }
                            ctx.stroke(path, with: .color(CaliTheme.gold.opacity(0.95)), lineWidth: 1.2)
                        } else if isSecondary {
                            ctx.drawLayer { layer in
                                layer.addFilter(.shadow(color: CaliTheme.todayBlue.opacity(0.60), radius: 7))
                                layer.fill(path, with: .color(CaliTheme.todayBlue.opacity(0.50)))
                            }
                            ctx.stroke(path, with: .color(CaliTheme.todayBlue.opacity(0.90)), lineWidth: 1.0)
                        }
                    }
                }
                .blendMode(.screen)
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

// MARK: - Photorealistic Carved Stone-Man ("Kivimies") 60fps Skeletal Sprite Rig

struct ExerciseMotionView: View {
    let exercise: AtlasExercise

    private enum MotionKind {
        case pullUp
        case dip
        case handstand
        case pikePushUp
        case pushUp
        case hammerCurl
        case ringRow
        case lSit
        case hangingLegRaise
        case pistolSquat
        case gluteBridge
        case burpee
        case mobility
        case jumpRopeBasic
        case jumpRopeBoxer
        case jumpRopeHighKnees
        case jumpRopeCrissCross
        case jumpRopeDouble
    }

    private var kind: MotionKind {
        let key = exercise.motionPresetId.isEmpty ? exercise.id : exercise.motionPresetId
        switch key {
        case "pullup": return .pullUp
        case "dip": return .dip
        case "handstand": return .handstand
        case "pike-pushup": return .pikePushUp
        case "pushup": return .pushUp
        case "hammer-curl": return .hammerCurl
        case "ring-row": return .ringRow
        case "lsit": return .lSit
        case "hanging-leg-raise": return .hangingLegRaise
        case "pistol-squat": return .pistolSquat
        case "nordic-curl": return .gluteBridge
        case "burpee-sprint": return .burpee
        case "shoulder-mobility": return .mobility
        case "jumprope-basic": return .jumpRopeBasic
        case "jumprope-boxer": return .jumpRopeBoxer
        case "jumprope-highknees": return .jumpRopeHighKnees
        case "jumprope-crisscross": return .jumpRopeCrissCross
        case "jumprope-double": return .jumpRopeDouble
        default:
            let n = exercise.name.lowercased()
            if n.contains("tupla") || n.contains("double") { return .jumpRopeDouble }
            if n.contains("risti") || n.contains("criss") { return .jumpRopeCrissCross }
            if n.contains("korkeat polvet") || n.contains("high knee") { return .jumpRopeHighKnees }
            if n.contains("vuorojalka") || n.contains("boxer") { return .jumpRopeBoxer }
            if n.contains("hyppynaru") || n.contains("jump rope") { return .jumpRopeBasic }
            if n.contains("l-sit") { return .lSit }
            if n.contains("leuanveto") || n.contains("pull") { return .pullUp }
            if n.contains("dip") { return .dip }
            if n.contains("handstand") || n.contains("käsilläseisonta") { return .handstand }
            if n.contains("pike") || n.contains("hspu") { return .pikePushUp }
            if n.contains("punnerrus") || n.contains("push") { return .pushUp }
            if n.contains("soutu") || n.contains("row") { return .ringRow }
            if n.contains("pistooli") || n.contains("kyykky") || n.contains("squat") { return .pistolSquat }
            if n.contains("glute") || n.contains("silta") || n.contains("takareisi") { return .gluteBridge }
            if n.contains("jalannosto") { return .hangingLegRaise }
            if n.contains("burpee") { return .burpee }
            if n.contains("liikkuvuus") || n.contains("venyttely") { return .mobility }
            return .hammerCurl
        }
    }

    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
        a + (b - a) * t
    }

    private func lerpPt(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))
    }

    private func smoothstep(_ u: CGFloat) -> CGFloat {
        let c = max(0, min(1, u))
        return c * c * (3 - 2 * c)
    }

    private func solveIK(root: CGPoint, target: CGPoint, l1: CGFloat, l2: CGFloat, bendSign: CGFloat) -> CGPoint {
        let dx = target.x - root.x
        let dy = target.y - root.y
        let rawDist = hypot(dx, dy)
        let dist = max(abs(l1 - l2) + 0.5, min(l1 + l2 - 0.5, rawDist))
        let baseAngle = atan2(dy, dx)
        let cosA = max(-1.0, min(1.0, (l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist)))
        let angle = baseAngle + bendSign * acos(cosA)
        return CGPoint(x: root.x + cos(angle) * l1, y: root.y + sin(angle) * l1)
    }

    private func spineHead(sh: CGPoint, hip: CGPoint, dist: CGFloat = 15.0) -> (CGPoint, CGFloat) {
        let dx = sh.x - hip.x
        let dy = sh.y - hip.y
        let len = max(1.0, hypot(dx, dy))
        let pt = CGPoint(x: sh.x + (dx / len) * dist, y: sh.y + (dy / len) * dist)
        let angDeg = atan2(dy, dx) * 180.0 / .pi + 90.0
        return (pt, angDeg)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let smooth = CGFloat((sin(t * 2.2 - .pi * 0.5) + 1.0) * 0.5)

            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5
                let sc = h / 196.0

                // Resolve all 10 photorealistic carved-stone Kivimies puppet textures
                let spHeadF = ctx.resolve(Image("km-head-front"))
                let spHeadS = ctx.resolve(Image("km-head-side"))
                let spTorsoF = ctx.resolve(Image("km-torso-front"))
                let spTorsoS = ctx.resolve(Image("km-torso-side"))
                let spUArm = ctx.resolve(Image("km-upper-arm"))
                let spFArm = ctx.resolve(Image("km-forearm"))
                let spFArmWrap = ctx.resolve(Image("km-forearm-wrap"))
                let spThigh = ctx.resolve(Image("km-thigh"))
                let spCalfF = ctx.resolve(Image("km-calf-front"))
                let spCalfS = ctx.resolve(Image("km-calf-side"))

                // Exact normalized bone anchor fractions matching km-* PNGs
                let uaA: CGFloat = 0.210, uaB: CGFloat = 0.863
                let faA: CGFloat = 0.109, faB: CGFloat = 0.822
                let thA: CGFloat = 0.163, thB: CGFloat = 0.827
                let cfA: CGFloat = 0.105, cfB: CGFloat = 0.807
                let csA: CGFloat = 0.101, csB: CGFloat = 0.843
                let tfA: CGFloat = 0.168, tfB: CGFloat = 0.778
                let tsA: CGFloat = 0.150, tsB: CGFloat = 0.767

                // Fixed anatomical widths (scaled smoothly with Canvas height)
                let wUArm: CGFloat = 19.0 * sc
                let wFArm: CGFloat = 15.0 * sc
                let wThigh: CGFloat = 21.0 * sc
                let wCalfF: CGFloat = 18.0 * sc
                let wCalfS: CGFloat = 24.0 * sc
                let wTorsoF: CGFloat = 44.0 * sc
                let wTorsoS: CGFloat = 31.0 * sc

                let equipColor = Color.white.opacity(0.32)
                let floorLine = Color.white.opacity(0.20)
                let goldAccent = CaliTheme.gold

                func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                    CGPoint(x: cx + x * sc, y: y * sc)
                }

                // Draw sleek, seamless Apple Fitness+ style OLED anatomical capsule segment from p1 -> p2
                func drawBone(
                    _ sprite: GraphicsContext.ResolvedImage,
                    from p1: CGPoint,
                    to p2: CGPoint,
                    anchorA: CGFloat,
                    anchorB: CGFloat,
                    width: CGFloat,
                    flipX: Bool = false,
                    far: Bool = false
                ) {
                    _ = sprite; _ = anchorA; _ = anchorB; _ = flipX
                    let dx = p2.x - p1.x
                    let dy = p2.y - p1.y
                    let len = max(1.0, hypot(dx, dy))
                    let isTorso = width >= 26.0 * sc
                    let isFrontTorso = width >= 38.0 * sc
                    let thickness = isTorso ? min(width * 0.72, 26.0 * sc) : min(width * 0.54, 11.5 * sc)
                    let baseColor: Color = far
                        ? Color(red: 0.36, green: 0.40, blue: 0.47).opacity(0.62)
                        : (isTorso
                            ? Color(red: 0.84, green: 0.87, blue: 0.92)
                            : Color(red: 0.76, green: 0.80, blue: 0.87))

                    if isTorso && !far {
                        // Subtle gold athletic spotlight behind torso
                        let mid = CGPoint(x: (p1.x + p2.x) * 0.5, y: (p1.y + p2.y) * 0.5)
                        let haloR = max(len * 0.72, 26.0 * sc)
                        let halo = Path(ellipseIn: CGRect(x: mid.x - haloR, y: mid.y - haloR, width: haloR * 2, height: haloR * 2))
                        ctx.fill(halo, with: .color(goldAccent.opacity(0.11)))
                    }

                    if isFrontTorso {
                        // Athletic tapered V-torso spanning full shoulder width (±18*sc) to hip width (±10.5*sc)
                        // so front-view arms and legs attach seamlessly with zero gaps.
                        let nx = -dy / len
                        let ny = dx / len
                        let shHalf: CGFloat = 18.0 * sc
                        let hipHalf: CGFloat = 10.5 * sc
                        let p1L = CGPoint(x: p1.x + nx * shHalf, y: p1.y + ny * shHalf)
                        let p1R = CGPoint(x: p1.x - nx * shHalf, y: p1.y - ny * shHalf)
                        let p2R = CGPoint(x: p2.x - nx * hipHalf, y: p2.y - ny * hipHalf)
                        let p2L = CGPoint(x: p2.x + nx * hipHalf, y: p2.y + ny * hipHalf)

                        var poly = Path()
                        poly.move(to: p1L)
                        poly.addLine(to: p1R)
                        poly.addLine(to: p2R)
                        poly.addLine(to: p2L)
                        poly.closeSubpath()
                        ctx.fill(poly, with: .color(baseColor))

                        // Rounded shoulder bar & pelvis bar
                        var shBar = Path(); shBar.move(to: p1L); shBar.addLine(to: p1R)
                        ctx.stroke(shBar, with: .color(baseColor), style: StrokeStyle(lineWidth: 11.0 * sc, lineCap: .round))
                        var hipBar = Path(); hipBar.move(to: p2L); hipBar.addLine(to: p2R)
                        ctx.stroke(hipBar, with: .color(baseColor), style: StrokeStyle(lineWidth: 10.0 * sc, lineCap: .round))

                        // Subtle gold spine highlight
                        var spine = Path(); spine.move(to: p1); spine.addLine(to: p2)
                        ctx.stroke(spine, with: .color(goldAccent.opacity(0.32)), style: StrokeStyle(lineWidth: max(2.0, 5.5 * sc), lineCap: .round))
                        return
                    }

                    var line = Path()
                    line.move(to: p1)
                    line.addLine(to: p2)

                    // Smooth rounded capsule limb
                    ctx.stroke(
                        line,
                        with: .color(baseColor),
                        style: StrokeStyle(lineWidth: thickness, lineCap: .round, lineJoin: .round)
                    )

                    // Crisp inner highlight along front limbs & torso for sculpted OLED depth
                    if !far {
                        ctx.stroke(
                            line,
                            with: .color(isTorso ? goldAccent.opacity(0.32) : Color.white.opacity(0.22)),
                            style: StrokeStyle(lineWidth: max(2.0, thickness * 0.28), lineCap: .round)
                        )
                    }

                    // Seamless joint cap at p1 (prevents any detached-shoulder/hip gaps)
                    let jointR = thickness * 0.46
                    let jRect = CGRect(x: p1.x - jointR, y: p1.y - jointR, width: jointR * 2, height: jointR * 2)
                    ctx.fill(Path(ellipseIn: jRect), with: .color(far ? baseColor : (isTorso ? goldAccent.opacity(0.55) : baseColor)))
                }

                func drawHead(
                    _ sprite: GraphicsContext.ResolvedImage,
                    at center: CGPoint,
                    height: CGFloat,
                    angleDeg: CGFloat = 0,
                    flipX: Bool = false
                ) {
                    _ = sprite; _ = angleDeg; _ = flipX
                    let r = max(7.0 * sc, height * 0.36)
                    let headRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: headRect), with: .color(Color(red: 0.87, green: 0.90, blue: 0.95)))
                    ctx.stroke(Path(ellipseIn: headRect), with: .color(goldAccent.opacity(0.45)), lineWidth: 1.2)
                }

                func horizontalLine(_ y: CGFloat, from x0: CGFloat = 0.10, to x1: CGFloat = 0.90, color: Color = floorLine, width: CGFloat = 2.0) {
                    var p = Path()
                    p.move(to: CGPoint(x: w * x0, y: y * sc))
                    p.addLine(to: CGPoint(x: w * x1, y: y * sc))
                    ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }

                func drawJumpRope(handL: CGPoint, handR: CGPoint, angle: CGFloat, floorY: CGFloat, behindPass: Bool, crossed: Bool = false) {
                    let s = sin(angle)
                    let isBehind = cos(angle) < 0
                    guard isBehind == behindPass else { return }

                    let pL = pt(handL.x, handL.y)
                    let pR = pt(handR.x, handR.y)
                    let topY = pL.y - 80 * sc
                    let apexY = lerp(topY, (floorY + 3) * sc, (s + 1.0) * 0.5)
                    let midX = (pL.x + pR.x) * 0.5
                    let spread: CGFloat = (crossed ? 26 : 44) * sc

                    var rope = Path()
                    rope.move(to: pL)
                    rope.addCurve(
                        to: pR,
                        control1: CGPoint(x: midX - spread, y: apexY),
                        control2: CGPoint(x: midX + spread, y: apexY)
                    )
                    let ropeAlpha: Double = behindPass ? 0.35 : 0.90
                    ctx.stroke(rope, with: .color(goldAccent.opacity(ropeAlpha)), style: StrokeStyle(lineWidth: behindPass ? 1.8 : 2.5, lineCap: .round))
                }

                // MARK: - 17 Authentic Natural Kivimies Exercise Animations

                switch kind {
                case .handstand:
                    let floorY: CGFloat = 172
                    horizontalLine(floorY, from: 0.14, to: 0.86, color: equipColor, width: 3.0)
                    let sway = CGFloat(sin(t * 1.8)) * 3.5
                    let dip = smooth * 14.0
                    let handL = CGPoint(x: -14, y: floorY - 2)
                    let handR = CGPoint(x: 14, y: floorY - 2)
                    let shC = CGPoint(x: sway * 0.35, y: 126 + dip)
                    let shL = CGPoint(x: shC.x - 14, y: shC.y)
                    let shR = CGPoint(x: shC.x + 14, y: shC.y)
                    let elbL = solveIK(root: shL, target: handL, l1: 24, l2: 24, bendSign: -1)
                    let elbR = solveIK(root: shR, target: handR, l1: 24, l2: 24, bendSign: 1)
                    let hipC = CGPoint(x: sway * 0.75, y: 80 + dip)
                    let hipL = CGPoint(x: hipC.x - 7, y: hipC.y)
                    let hipR = CGPoint(x: hipC.x + 7, y: hipC.y)
                    let kneeL = CGPoint(x: sway * 0.9 - 6, y: 46 + dip)
                    let kneeR = CGPoint(x: sway * 0.9 + 6, y: 46 + dip)
                    let footL = CGPoint(x: sway - 5, y: 16 + dip)
                    let footR = CGPoint(x: sway + 5, y: 16 + dip)
                    let headPt = CGPoint(x: shC.x, y: shC.y + 15)

                    drawBone(spThigh, from: pt(hipL.x, hipL.y), to: pt(kneeL.x, kneeL.y), anchorA: thA, anchorB: thB, width: wThigh, far: true)
                    drawBone(spCalfF, from: pt(kneeL.x, kneeL.y), to: pt(footL.x, footL.y), anchorA: cfA, anchorB: cfB, width: wCalfF, far: true)
                    drawBone(spThigh, from: pt(hipR.x, hipR.y), to: pt(kneeR.x, kneeR.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfF, from: pt(kneeR.x, kneeR.y), to: pt(footR.x, footR.y), anchorA: cfA, anchorB: cfB, width: wCalfF)
                    drawBone(spTorsoF, from: pt(shC.x, shC.y), to: pt(hipC.x, hipC.y), anchorA: tfA, anchorB: tfB, width: wTorsoF)
                    drawBone(spUArm, from: pt(shL.x, shL.y), to: pt(elbL.x, elbL.y), anchorA: uaA, anchorB: uaB, width: wUArm, far: true)
                    drawBone(spFArm, from: pt(elbL.x, elbL.y), to: pt(handL.x, handL.y), anchorA: faA, anchorB: faB, width: wFArm, far: true)
                    drawBone(spUArm, from: pt(shR.x, shR.y), to: pt(elbR.x, elbR.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArm, from: pt(elbR.x, elbR.y), to: pt(handR.x, handR.y), anchorA: faA, anchorB: faB, width: wFArm)
                    drawHead(spHeadF, at: pt(headPt.x, headPt.y), height: 22 * sc, angleDeg: 180)

                case .pullUp:
                    let barY: CGFloat = 24
                    horizontalLine(barY, from: 0.14, to: 0.86, color: equipColor, width: 4.0)
                    let lift = smooth * 38
                    let headPt = CGPoint(x: 0, y: 66 - lift)
                    let shC = CGPoint(x: 0, y: headPt.y + 16)
                    let hipC = CGPoint(x: 0, y: headPt.y + 60)
                    let shL = CGPoint(x: -17, y: shC.y)
                    let shR = CGPoint(x: 17, y: shC.y)
                    let hipL = CGPoint(x: -9, y: hipC.y)
                    let hipR = CGPoint(x: 9, y: hipC.y)
                    let handL = CGPoint(x: -28, y: barY + 2)
                    let handR = CGPoint(x: 28, y: barY + 2)
                    let elbL = solveIK(root: shL, target: handL, l1: 29, l2: 29, bendSign: -1)
                    let elbR = solveIK(root: shR, target: handR, l1: 29, l2: 29, bendSign: 1)
                    let kneeL = CGPoint(x: -11, y: hipC.y + 28)
                    let kneeR = CGPoint(x: 11, y: hipC.y + 28)
                    let footL = CGPoint(x: -5, y: kneeL.y + 24)
                    let footR = CGPoint(x: 5, y: kneeR.y + 24)

                    drawBone(spThigh, from: pt(hipL.x, hipL.y), to: pt(kneeL.x, kneeL.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfF, from: pt(kneeL.x, kneeL.y), to: pt(footL.x, footL.y), anchorA: cfA, anchorB: cfB, width: wCalfF)
                    drawBone(spThigh, from: pt(hipR.x, hipR.y), to: pt(kneeR.x, kneeR.y), anchorA: thA, anchorB: thB, width: wThigh, flipX: true)
                    drawBone(spCalfF, from: pt(kneeR.x, kneeR.y), to: pt(footR.x, footR.y), anchorA: cfA, anchorB: cfB, width: wCalfF, flipX: true)
                    drawBone(spTorsoF, from: pt(shC.x, shC.y), to: pt(hipC.x, hipC.y), anchorA: tfA, anchorB: tfB, width: wTorsoF)
                    drawBone(spUArm, from: pt(shL.x, shL.y), to: pt(elbL.x, elbL.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArmWrap, from: pt(elbL.x, elbL.y), to: pt(handL.x, handL.y), anchorA: faA, anchorB: faB, width: wFArm)
                    drawBone(spUArm, from: pt(shR.x, shR.y), to: pt(elbR.x, elbR.y), anchorA: uaA, anchorB: uaB, width: wUArm, flipX: true)
                    drawBone(spFArm, from: pt(elbR.x, elbR.y), to: pt(handR.x, handR.y), anchorA: faA, anchorB: faB, width: wFArm, flipX: true)
                    drawHead(spHeadF, at: pt(headPt.x, headPt.y + 2), height: 25 * sc)

                case .dip:
                    let barY: CGFloat = 96
                    let fl: CGFloat = 180
                    horizontalLine(fl)
                    var bars = Path()
                    bars.move(to: pt(-48, barY)); bars.addLine(to: pt(48, barY))
                    bars.move(to: pt(-42, barY)); bars.addLine(to: pt(-42, fl))
                    bars.move(to: pt(42, barY)); bars.addLine(to: pt(42, fl))
                    ctx.stroke(bars, with: .color(equipColor), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

                    let drop = smooth * 22
                    let lean = smooth * 9
                    let hand = CGPoint(x: 4, y: barY)
                    let sh = CGPoint(x: 8 + lean, y: barY - 38 + drop)
                    let hip = CGPoint(x: -2, y: sh.y + 42)
                    let knee = CGPoint(x: hip.x + 12, y: hip.y + 22)
                    let foot = CGPoint(x: knee.x - 18, y: knee.y + 18)
                    let elb = solveIK(root: sh, target: hand, l1: 23, l2: 23, bendSign: 1)
                    let (headPos, headAng) = spineHead(sh: sh, hip: hip, dist: 15)

                    drawBone(spUArm, from: pt(sh.x - 5, sh.y), to: pt(elb.x - 6, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.90, far: true)
                    drawBone(spFArm, from: pt(elb.x - 6, elb.y), to: pt(hand.x - 6, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x - 4, hip.y), to: pt(knee.x - 4, knee.y), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x - 4, knee.y), to: pt(foot.x - 4, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS)
                    drawHead(spHeadS, at: pt(headPos.x, headPos.y), height: 25 * sc, angleDeg: headAng * 0.7)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm)

                case .pikePushUp:
                    let fl: CGFloat = 168
                    horizontalLine(fl)
                    let drop = smooth * 24
                    let hand = CGPoint(x: 36, y: fl - 4)
                    let foot = CGPoint(x: -48, y: fl - 6)
                    let hip = CGPoint(x: -8 + smooth * 4, y: fl - 82 + drop * 0.15)
                    let sh = CGPoint(x: 26 + smooth * 7, y: fl - 44 + drop)
                    let knee = lerpPt(hip, foot, 0.52)
                    let elb = solveIK(root: sh, target: hand, l1: 24, l2: 24, bendSign: 1)
                    let (headPos, headAng) = spineHead(sh: sh, hip: hip, dist: 15)

                    drawBone(spThigh, from: pt(hip.x - 4, hip.y), to: pt(knee.x - 4, knee.y), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x - 4, knee.y), to: pt(foot.x - 4, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    // Prone pike: flipX=false aligns chest toward floor & knees!
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS, flipX: false)
                    drawHead(spHeadS, at: pt(headPos.x, headPos.y), height: 24 * sc, angleDeg: headAng)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm)

                case .pushUp:
                    let fl: CGFloat = 160
                    horizontalLine(fl)
                    let drop = smooth * 24
                    let foot = CGPoint(x: -60, y: fl - 6)
                    let hand = CGPoint(x: 40, y: fl - 4)
                    let sh = CGPoint(x: 36, y: fl - 44 + drop)
                    let hip = lerpPt(foot, sh, 0.54)
                    let knee = lerpPt(foot, hip, 0.50)
                    let elb = solveIK(root: sh, target: hand, l1: 23, l2: 24, bendSign: 1)
                    let (headPos, headAng) = spineHead(sh: sh, hip: hip, dist: 16)

                    drawBone(spThigh, from: pt(hip.x, hip.y - 2), to: pt(knee.x, knee.y - 3), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x, knee.y - 3), to: pt(foot.x + 4, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    // Prone plank: flipX=false aligns chest cleanly toward floor!
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS, flipX: false)
                    drawHead(spHeadS, at: pt(headPos.x, headPos.y), height: 24 * sc, angleDeg: headAng * 0.85)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm)

                case .hammerCurl:
                    let fl: CGFloat = 176
                    horizontalLine(fl)
                    let curlL = CGFloat((sin(t * 2.4) + 1.0) * 0.5)
                    let curlR = CGFloat((sin(t * 2.4 + .pi) + 1.0) * 0.5)
                    let headPt = CGPoint(x: 0, y: fl - 130)
                    let shC = CGPoint(x: 0, y: headPt.y + 17)
                    let hipC = CGPoint(x: 0, y: headPt.y + 62)
                    let shL = CGPoint(x: -18, y: shC.y)
                    let shR = CGPoint(x: 18, y: shC.y)
                    let hipL = CGPoint(x: -10, y: hipC.y)
                    let hipR = CGPoint(x: 10, y: hipC.y)
                    let kneeL = CGPoint(x: -11, y: fl - 38)
                    let kneeR = CGPoint(x: 11, y: fl - 38)
                    let footL = CGPoint(x: -12, y: fl - 6)
                    let footR = CGPoint(x: 12, y: fl - 6)

                    drawBone(spThigh, from: pt(hipL.x, hipL.y), to: pt(kneeL.x, kneeL.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfF, from: pt(kneeL.x, kneeL.y), to: pt(footL.x, footL.y), anchorA: cfA, anchorB: cfB, width: wCalfF)
                    drawBone(spThigh, from: pt(hipR.x, hipR.y), to: pt(kneeR.x, kneeR.y), anchorA: thA, anchorB: thB, width: wThigh, flipX: true)
                    drawBone(spCalfF, from: pt(kneeR.x, kneeR.y), to: pt(footR.x, footR.y), anchorA: cfA, anchorB: cfB, width: wCalfF, flipX: true)
                    drawBone(spTorsoF, from: pt(shC.x, shC.y), to: pt(hipC.x, hipC.y), anchorA: tfA, anchorB: tfB, width: wTorsoF)

                    let elbL = CGPoint(x: shL.x - 5, y: shL.y + 25)
                    let elbR = CGPoint(x: shR.x + 5, y: shR.y + 25)
                    // Constant-length smooth forearm arc (never collapses at 90 degrees!)
                    let angL = curlL * .pi * 0.78
                    let angR = curlR * .pi * 0.78
                    let handL = CGPoint(x: elbL.x - sin(angL) * 11 - 2, y: elbL.y + cos(angL) * 23)
                    let handR = CGPoint(x: elbR.x + sin(angR) * 11 + 2, y: elbR.y + cos(angR) * 23)

                    func dumbbell(_ pos: CGPoint) {
                        let p = pt(pos.x, pos.y)
                        let db = Path(roundedRect: CGRect(x: p.x - 5 * sc, y: p.y - 8 * sc, width: 10 * sc, height: 16 * sc), cornerRadius: 2.5)
                        ctx.fill(db, with: .color(goldAccent.opacity(0.88)))
                        ctx.stroke(db, with: .color(Color.black.opacity(0.85)), lineWidth: 1.0)
                    }

                    drawBone(spUArm, from: pt(shL.x, shL.y), to: pt(elbL.x, elbL.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.95)
                    drawBone(spFArmWrap, from: pt(elbL.x, elbL.y), to: pt(handL.x, handL.y), anchorA: faA, anchorB: faB, width: wFArm * 0.95)
                    dumbbell(handL)

                    drawBone(spUArm, from: pt(shR.x, shR.y), to: pt(elbR.x, elbR.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.95, flipX: true)
                    drawBone(spFArm, from: pt(elbR.x, elbR.y), to: pt(handR.x, handR.y), anchorA: faA, anchorB: faB, width: wFArm * 0.95, flipX: true)
                    dumbbell(handR)

                    drawHead(spHeadF, at: pt(headPt.x, headPt.y + 2), height: 26 * sc)

                case .ringRow:
                    let fl: CGFloat = 168
                    horizontalLine(fl)
                    let pull = smooth * 28
                    let ringPos = CGPoint(x: 22, y: 82)
                    var strap = Path()
                    strap.move(to: pt(ringPos.x, 8))
                    strap.addLine(to: pt(ringPos.x, ringPos.y - 6))
                    ctx.stroke(strap, with: .color(equipColor), lineWidth: 2.5)
                    let rp = pt(ringPos.x, ringPos.y)
                    ctx.stroke(Path(ellipseIn: CGRect(x: rp.x - 6 * sc, y: rp.y - 6 * sc, width: 12 * sc, height: 12 * sc)), with: .color(goldAccent.opacity(0.85)), lineWidth: 2.2)

                    let foot = CGPoint(x: -58, y: fl - 6)
                    let sh = CGPoint(x: 20, y: fl - 38 - pull)
                    let hip = lerpPt(foot, sh, 0.54)
                    let knee = lerpPt(foot, hip, 0.50)
                    let elb = solveIK(root: sh, target: ringPos, l1: 24, l2: 24, bendSign: -1)
                    let (headPos, _) = spineHead(sh: sh, hip: hip, dist: 15)

                    drawBone(spThigh, from: pt(hip.x, hip.y - 3), to: pt(knee.x, knee.y - 3), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x, knee.y - 3), to: pt(foot.x + 3, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, flipX: true, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS, flipX: true)
                    // Supine ring row: flipX=true puts chest facing UP toward rings!
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS, flipX: true)
                    drawHead(spHeadS, at: pt(headPos.x, headPos.y), height: 24 * sc, angleDeg: -55, flipX: true)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(ringPos.x, ringPos.y), anchorA: faA, anchorB: faB, width: wFArm)

                case .lSit:
                    let fl: CGFloat = 166
                    let pY: CGFloat = fl - 11
                    horizontalLine(fl)
                    var par = Path()
                    par.move(to: pt(-28, pY)); par.addLine(to: pt(10, pY))
                    par.move(to: pt(-24, pY)); par.addLine(to: pt(-24, fl))
                    par.move(to: pt(6, pY)); par.addLine(to: pt(6, fl))
                    ctx.stroke(par, with: .color(equipColor), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))

                    let lift = smooth * 5
                    let hand = CGPoint(x: -8, y: pY)
                    let sh = CGPoint(x: -10, y: pY - 48 - lift)
                    let hip = CGPoint(x: -8, y: pY - 6 - lift)
                    let knee = CGPoint(x: hip.x + 34, y: hip.y - 2 - lift * 0.4)
                    let foot = CGPoint(x: knee.x + 34, y: knee.y - 2 - lift * 0.4)
                    let elb = lerpPt(sh, hand, 0.48)

                    drawBone(spUArm, from: pt(sh.x - 4, sh.y), to: pt(elb.x - 4, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.88, far: true)
                    drawBone(spFArm, from: pt(elb.x - 4, elb.y), to: pt(hand.x - 4, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.88, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y - 4), to: pt(knee.x, knee.y - 4), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x, knee.y - 4), to: pt(foot.x, foot.y - 4), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS)
                    drawHead(spHeadS, at: pt(sh.x + 2, sh.y - 15), height: 25 * sc)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.94)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.94)

                case .hangingLegRaise:
                    let barY: CGFloat = 22
                    horizontalLine(barY, from: 0.18, to: 0.82, color: equipColor, width: 4.0)
                    let hand = CGPoint(x: -14, y: barY + 2)
                    let sh = CGPoint(x: -14, y: barY + 42)
                    let hip = CGPoint(x: -12 - smooth * 3, y: sh.y + 44)
                    let angle = smooth * (.pi * 0.56)
                    let legLen: CGFloat = 58
                    let knee = CGPoint(x: hip.x + sin(angle) * (legLen * 0.52), y: hip.y + cos(angle) * (legLen * 0.52))
                    let foot = CGPoint(x: hip.x + sin(angle) * legLen, y: hip.y + cos(angle) * legLen)
                    let elb = lerpPt(sh, hand, 0.48)

                    drawBone(spThigh, from: pt(hip.x - 3, hip.y - 3), to: pt(knee.x - 3, knee.y - 3), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x - 3, knee.y - 3), to: pt(foot.x - 3, foot.y - 3), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS)
                    drawHead(spHeadS, at: pt(sh.x + 5, sh.y - 12), height: 24 * sc)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.94)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.94)

                case .pistolSquat:
                    let fl: CGFloat = 172
                    horizontalLine(fl)
                    let depth = smooth
                    let foot = CGPoint(x: -12, y: fl - 6)
                    let hip = CGPoint(x: lerp(-10, -24, depth), y: lerp(fl - 72, fl - 30, depth))
                    let knee = solveIK(root: hip, target: foot, l1: 35, l2: 35, bendSign: -1)
                    let sh = CGPoint(x: hip.x + lerp(2, 16, depth), y: hip.y - 44)
                    let freeFoot = CGPoint(x: hip.x + lerp(16, 62, depth), y: lerp(fl - 8, hip.y + 2, depth))
                    let freeKnee = lerpPt(hip, freeFoot, 0.52)
                    let hand = CGPoint(x: sh.x + lerp(18, 46, depth), y: sh.y + lerp(22, 4, depth))
                    let elb = lerpPt(sh, hand, 0.48)

                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(freeKnee.x, freeKnee.y), anchorA: thA, anchorB: thB, width: wThigh * 0.92, far: true)
                    drawBone(spCalfS, from: pt(freeKnee.x, freeKnee.y), to: pt(freeFoot.x, freeFoot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.92, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS)
                    drawHead(spHeadS, at: pt(sh.x + 4, sh.y - 15), height: 25 * sc, angleDeg: 8)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.94)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.94)

                case .gluteBridge:
                    let fl: CGFloat = 160
                    horizontalLine(fl)
                    let lift = smooth * 32
                    let sh = CGPoint(x: -44, y: fl - 12)
                    let hip = CGPoint(x: -4, y: fl - 12 - lift)
                    let foot = CGPoint(x: 48, y: fl - 6)
                    let knee = solveIK(root: hip, target: foot, l1: 36, l2: 36, bendSign: -1)
                    let hand = CGPoint(x: 8, y: fl - 6)
                    let elb = lerpPt(sh, hand, 0.5)

                    drawBone(spThigh, from: pt(hip.x, hip.y - 3), to: pt(knee.x - 4, knee.y - 3), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x - 4, knee.y - 3), to: pt(foot.x - 4, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS)
                    drawHead(spHeadS, at: pt(sh.x - 16, sh.y - 2), height: 24 * sc, angleDeg: -82)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.90)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.90)

                case .burpee:
                    let fl: CGFloat = 172
                    horizontalLine(fl)
                    let cycle = CGFloat((t / 2.8).truncatingRemainder(dividingBy: 1.0))

                    // Consistent right-facing keyframes with natural segment lengths & zero flip pops
                    let sFoot = CGPoint(x: -4, y: fl - 6),  sHip = CGPoint(x: -4, y: fl - 66),  sSh = CGPoint(x: 0, y: fl - 108),  sHand = CGPoint(x: 6, y: fl - 66)
                    let cFoot = CGPoint(x: -12, y: fl - 6), cHip = CGPoint(x: -26, y: fl - 34), cSh = CGPoint(x: 10, y: fl - 54),  cHand = CGPoint(x: 24, y: fl - 8)
                    let pFoot = CGPoint(x: -60, y: fl - 6), pHip = CGPoint(x: -8, y: fl - 26),  pSh = CGPoint(x: 34, y: fl - 34),  pHand = CGPoint(x: 38, y: fl - 6)
                    let jOff: CGFloat = 18
                    let jFoot = CGPoint(x: -4, y: fl - 6 - jOff), jHip = CGPoint(x: -4, y: fl - 66 - jOff), jSh = CGPoint(x: 0, y: fl - 108 - jOff), jHand = CGPoint(x: 6, y: fl - 148 - jOff)

                    let foot, hip, sh, hand: CGPoint
                    let plankBlend: CGFloat
                    if cycle < 0.20 {
                        let u = smoothstep(cycle / 0.20)
                        foot = lerpPt(sFoot, cFoot, u); hip = lerpPt(sHip, cHip, u); sh = lerpPt(sSh, cSh, u); hand = lerpPt(sHand, cHand, u)
                        plankBlend = 0
                    } else if cycle < 0.48 {
                        let u = smoothstep((cycle - 0.20) / 0.28)
                        foot = lerpPt(cFoot, pFoot, u); hip = lerpPt(cHip, pHip, u); sh = lerpPt(cSh, pSh, u); hand = lerpPt(cHand, pHand, u)
                        plankBlend = u
                    } else if cycle < 0.72 {
                        let u = smoothstep((cycle - 0.48) / 0.24)
                        foot = lerpPt(pFoot, cFoot, u); hip = lerpPt(pHip, cHip, u); sh = lerpPt(pSh, cSh, u); hand = lerpPt(pHand, cHand, u)
                        plankBlend = 1 - u
                    } else if cycle < 0.88 {
                        let u = smoothstep((cycle - 0.72) / 0.16)
                        foot = lerpPt(cFoot, jFoot, u); hip = lerpPt(cHip, jHip, u); sh = lerpPt(cSh, jSh, u); hand = lerpPt(cHand, jHand, u)
                        plankBlend = 0
                    } else {
                        let u = smoothstep((cycle - 0.88) / 0.12)
                        foot = lerpPt(jFoot, sFoot, u); hip = lerpPt(jHip, sHip, u); sh = lerpPt(jSh, sSh, u); hand = lerpPt(jHand, sHand, u)
                        plankBlend = 0
                    }

                    let ikKnee = solveIK(root: hip, target: foot, l1: 31, l2: 31, bendSign: -1)
                    let straightKnee = lerpPt(hip, foot, 0.50)
                    let knee = lerpPt(ikKnee, straightKnee, plankBlend)
                    let elb = solveIK(root: sh, target: hand, l1: 23, l2: 23, bendSign: cycle < 0.74 ? 1 : -1)
                    let (headPos, headAng) = spineHead(sh: sh, hip: hip, dist: 15)

                    drawBone(spThigh, from: pt(hip.x - 3, hip.y - 2), to: pt(knee.x - 3, knee.y - 2), anchorA: thA, anchorB: thB, width: wThigh * 0.90, far: true)
                    drawBone(spCalfS, from: pt(knee.x - 3, knee.y - 2), to: pt(foot.x - 3, foot.y), anchorA: csA, anchorB: csB, width: wCalfS * 0.90, far: true)
                    drawBone(spThigh, from: pt(hip.x, hip.y), to: pt(knee.x, knee.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfS, from: pt(knee.x, knee.y), to: pt(foot.x, foot.y), anchorA: csA, anchorB: csB, width: wCalfS)
                    drawBone(spTorsoS, from: pt(sh.x, sh.y), to: pt(hip.x, hip.y), anchorA: tsA, anchorB: tsB, width: wTorsoS, flipX: false)
                    drawHead(spHeadS, at: pt(headPos.x, headPos.y), height: 24 * sc, angleDeg: headAng * 0.82)
                    drawBone(spUArm, from: pt(sh.x, sh.y), to: pt(elb.x, elb.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.92)
                    drawBone(spFArmWrap, from: pt(elb.x, elb.y), to: pt(hand.x, hand.y), anchorA: faA, anchorB: faB, width: wFArm * 0.92)

                case .mobility:
                    let fl: CGFloat = 174
                    horizontalLine(fl)
                    let shift = CGFloat(sin(t * 1.4))
                    let depth = abs(shift)
                    let hipC = CGPoint(x: shift * 28, y: fl - 58 + depth * 22)
                    let shC = CGPoint(x: hipC.x, y: hipC.y - 44)
                    let shL = CGPoint(x: shC.x - 17, y: shC.y)
                    let shR = CGPoint(x: shC.x + 17, y: shC.y)
                    let hipL = CGPoint(x: hipC.x - 10, y: hipC.y)
                    let hipR = CGPoint(x: hipC.x + 10, y: hipC.y)

                    let footL = CGPoint(x: -44, y: fl - 6)
                    let footR = CGPoint(x: 44, y: fl - 6)
                    let kneeL = solveIK(root: hipL, target: footL, l1: 31, l2: 31, bendSign: 1)
                    let kneeR = solveIK(root: hipR, target: footR, l1: 31, l2: 31, bendSign: -1)

                    let reach = (1.0 - depth * 0.22)
                    let handL = CGPoint(x: shL.x - 14 - depth * 6, y: shL.y - 34 * reach)
                    let handR = CGPoint(x: shR.x + 14 + depth * 6, y: shR.y - 34 * reach)
                    let elbL = lerpPt(shL, handL, 0.5)
                    let elbR = lerpPt(shR, handR, 0.5)

                    drawBone(spThigh, from: pt(hipL.x, hipL.y), to: pt(kneeL.x, kneeL.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfF, from: pt(kneeL.x, kneeL.y), to: pt(footL.x, footL.y), anchorA: cfA, anchorB: cfB, width: wCalfF)
                    drawBone(spThigh, from: pt(hipR.x, hipR.y), to: pt(kneeR.x, kneeR.y), anchorA: thA, anchorB: thB, width: wThigh, flipX: true)
                    drawBone(spCalfF, from: pt(kneeR.x, kneeR.y), to: pt(footR.x, footR.y), anchorA: cfA, anchorB: cfB, width: wCalfF, flipX: true)
                    drawBone(spTorsoF, from: pt(shC.x, shC.y), to: pt(hipC.x, hipC.y), anchorA: tfA, anchorB: tfB, width: wTorsoF)
                    drawBone(spUArm, from: pt(shL.x, shL.y), to: pt(elbL.x, elbL.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.94)
                    drawBone(spFArmWrap, from: pt(elbL.x, elbL.y), to: pt(handL.x, handL.y), anchorA: faA, anchorB: faB, width: wFArm * 0.94)
                    drawBone(spUArm, from: pt(shR.x, shR.y), to: pt(elbR.x, elbR.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.94, flipX: true)
                    drawBone(spFArm, from: pt(elbR.x, elbR.y), to: pt(handR.x, handR.y), anchorA: faA, anchorB: faB, width: wFArm * 0.94, flipX: true)
                    drawHead(spHeadF, at: pt(hipC.x, shC.y - 16), height: 25 * sc)

                case .jumpRopeBasic, .jumpRopeBoxer, .jumpRopeHighKnees, .jumpRopeCrissCross, .jumpRopeDouble:
                    let fl: CGFloat = 176
                    horizontalLine(fl)

                    let speed: Double = (kind == .jumpRopeDouble) ? 10.5 : (kind == .jumpRopeHighKnees ? 7.8 : 6.4)
                    let ropeAngle = CGFloat(t * speed)
                    let hopPhase: CGFloat = (kind == .jumpRopeDouble)
                        ? max(0, CGFloat(sin(t * speed * 0.5)))
                        : max(0, CGFloat(sin(ropeAngle)))
                    let hopHeight: CGFloat = (kind == .jumpRopeDouble) ? 22 : (kind == .jumpRopeHighKnees ? 14 : 12)
                    let lift = hopPhase * hopHeight

                    let boxerShift: CGFloat = (kind == .jumpRopeBoxer) ? CGFloat(sin(t * speed * 0.5)) * 7 : 0
                    let headPt = CGPoint(x: boxerShift, y: fl - 128 - lift)
                    let shC = CGPoint(x: boxerShift, y: headPt.y + 17)
                    let hipC = CGPoint(x: boxerShift, y: headPt.y + 61)
                    let shL = CGPoint(x: boxerShift - 17, y: shC.y)
                    let shR = CGPoint(x: boxerShift + 17, y: shC.y)
                    let hipL = CGPoint(x: boxerShift - 9, y: hipC.y)
                    let hipR = CGPoint(x: boxerShift + 9, y: hipC.y)

                    let crossAmt: CGFloat = (kind == .jumpRopeCrissCross)
                        ? max(0, CGFloat(sin(t * speed * 0.5)))
                        : 0
                    let wristSpinX = CGFloat(cos(ropeAngle)) * 3.5
                    let wristSpinY = CGFloat(sin(ropeAngle)) * 3.5
                    let elbL = CGPoint(x: shL.x - 7, y: shL.y + 23)
                    let elbR = CGPoint(x: shR.x + 7, y: shR.y + 23)
                    let handL = CGPoint(
                        x: lerp(shL.x - 21, shR.x + 6, crossAmt) + wristSpinX,
                        y: shL.y + 35 + wristSpinY
                    )
                    let handR = CGPoint(
                        x: lerp(shR.x + 21, shL.x - 6, crossAmt) - wristSpinX,
                        y: shR.y + 35 + wristSpinY
                    )

                    drawJumpRope(handL: handL, handR: handR, angle: ropeAngle, floorY: fl, behindPass: true, crossed: crossAmt > 0.45)

                    let kneeL, kneeR, footL, footR: CGPoint
                    if kind == .jumpRopeHighKnees {
                        let hk = CGFloat(sin(t * speed * 0.5))
                        let liftL = max(0, hk) * 28
                        let liftR = max(0, -hk) * 28
                        kneeL = CGPoint(x: hipL.x - 2, y: hipL.y + 28 - liftL)
                        kneeR = CGPoint(x: hipR.x + 2, y: hipR.y + 28 - liftR)
                        footL = CGPoint(x: hipL.x - 2, y: min(fl - 6, kneeL.y + 28 - liftL * 0.25))
                        footR = CGPoint(x: hipR.x + 2, y: min(fl - 6, kneeR.y + 28 - liftR * 0.25))
                    } else if kind == .jumpRopeBoxer {
                        let step = CGFloat(sin(t * speed * 0.5))
                        let lLift = max(0, step) * 14
                        let rLift = max(0, -step) * 14
                        kneeL = CGPoint(x: hipL.x - 3, y: hipL.y + 29 - lLift * 0.4)
                        kneeR = CGPoint(x: hipR.x + 3, y: hipR.y + 29 - rLift * 0.4)
                        footL = CGPoint(x: hipL.x - 5, y: fl - 6 - lift - lLift)
                        footR = CGPoint(x: hipR.x + 5, y: fl - 6 - lift - rLift)
                    } else {
                        kneeL = CGPoint(x: hipL.x - 1, y: hipL.y + 29)
                        kneeR = CGPoint(x: hipR.x + 1, y: hipR.y + 29)
                        footL = CGPoint(x: hipL.x - 1, y: fl - 6 - lift)
                        footR = CGPoint(x: hipR.x + 1, y: fl - 6 - lift)
                    }

                    drawBone(spThigh, from: pt(hipL.x, hipL.y), to: pt(kneeL.x, kneeL.y), anchorA: thA, anchorB: thB, width: wThigh)
                    drawBone(spCalfF, from: pt(kneeL.x, kneeL.y), to: pt(footL.x, footL.y), anchorA: cfA, anchorB: cfB, width: wCalfF)
                    drawBone(spThigh, from: pt(hipR.x, hipR.y), to: pt(kneeR.x, kneeR.y), anchorA: thA, anchorB: thB, width: wThigh, flipX: true)
                    drawBone(spCalfF, from: pt(kneeR.x, kneeR.y), to: pt(footR.x, footR.y), anchorA: cfA, anchorB: cfB, width: wCalfF, flipX: true)
                    drawBone(spTorsoF, from: pt(shC.x, shC.y), to: pt(hipC.x, hipC.y), anchorA: tfA, anchorB: tfB, width: wTorsoF)
                    drawBone(spUArm, from: pt(shL.x, shL.y), to: pt(elbL.x, elbL.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.95)
                    drawBone(spFArmWrap, from: pt(elbL.x, elbL.y), to: pt(handL.x, handL.y), anchorA: faA, anchorB: faB, width: wFArm * 0.95)
                    drawBone(spUArm, from: pt(shR.x, shR.y), to: pt(elbR.x, elbR.y), anchorA: uaA, anchorB: uaB, width: wUArm * 0.95, flipX: true)
                    drawBone(spFArm, from: pt(elbR.x, elbR.y), to: pt(handR.x, handR.y), anchorA: faA, anchorB: faB, width: wFArm * 0.95, flipX: true)
                    drawHead(spHeadF, at: pt(headPt.x, headPt.y + 2), height: 25 * sc)

                    drawJumpRope(handL: handL, handR: handR, angle: ropeAngle, floorY: fl, behindPass: false, crossed: crossAmt > 0.45)
                }
            }
        }
    }
}
