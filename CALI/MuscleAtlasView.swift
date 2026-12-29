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
        motionPresetId: String? = nil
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

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Picker("Näkymä", selection: $mode) {
                    ForEach(AtlasMode.allCases, id: \.self) { m in
                        Text(lang.t(m.rawValue)).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 400)

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showCreateExercise = true
                } label: {
                    Image(systemName: "plus")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(CaliTheme.gold)
                        .frame(width: 32, height: 32)
                        .background(CaliTheme.gold.opacity(0.16))
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(CaliTheme.gold.opacity(0.5), lineWidth: 0.9))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Lisää oma liike")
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
                            Text("Piilotetut liikkeet (\(personal.prefs.hiddenExerciseIds.count))")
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
                                Button("Näytä") {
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
                    mode = .jumpRope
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
                                Text(g.rawValue)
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
                        Text("HYPPYNARU · AJASTIN")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)
                        Text(jrTimer.finishedBanner
                             ? "Hyppynaru suoritettu! 🔥"
                             : (jrTimer.isWorkPhase ? "HYPPY · Erä \(jrTimer.currentRound) / \(jrTimer.rounds)" : "LEPO · Seuraava erä \(jrTimer.currentRound + 1) / \(jrTimer.rounds)"))
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(jrTimer.finishedBanner ? CaliTheme.gold : phaseAccent)
                        Text("Arvio: ~\(jrTimer.estimatedJumps) hyppyä · työ \(TimerController.fmtSecShort(jrTimer.completedWorkSec))")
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
                            Text("Kirjaa kalenteriin")
                                .font(.caption.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CaliPillButtonStyle(primary: true))

                    Button {
                        timer.applyIntervalPreset(work: jrTimer.workSec, rest: max(5, jrTimer.restSec), rounds: jrTimer.rounds)
                        timer.mode = .interval
                        NotificationCenter.default.post(name: Notification.Name("caliOpenIntervalTab"), object: nil)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "timer")
                                .font(.caption.weight(.semibold))
                            Text("Iso ajastin")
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
                    Text("Hyppynaruliikkeet & tekniikat")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("\(visibleJumpRopeExercises.count) kpl")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }

                Button {
                    startGuidedFromAtlas(title: "Hyppynaru · Kunto & Rytmi", exercises: visibleJumpRopeExercises)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill").font(.caption.weight(.bold))
                        Text("Aloita ohjattu hyppynarutreeni")
                            .font(.subheadline.weight(.bold))
                        Spacer()
                        Text("\(visibleJumpRopeExercises.count) liikettä")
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
                                    Text(pkg.rawValue)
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
            let isTimed = ex.isJumpRope || ex.id == "lsit" || ex.name.lowercased().contains("pito") || ex.name.lowercased().contains("lankku")
            return WorkoutExercise(
                id: "atlas_\(ex.id)",
                name: ex.name,
                muscles: ex.primary.map(\.rawValue).joined(separator: ", "),
                phase: "main",
                sets: 3,
                target: ex.isJumpRope ? "1:00" : (isTimed ? "30–45 s" : "8–12"),
                holdSeconds: ex.isJumpRope ? 60 : (isTimed ? 35 : 0),
                restSeconds: ex.isJumpRope ? 30 : 75,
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
        HStack(spacing: 10) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                activeExercise = ex
            } label: {
                HStack(spacing: 12) {
                    Image(ex.poseAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 34, height: 34)
                        .padding(3)
                        .background(Color.black)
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
                    if !personal.prefs.quickHideControls {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                }
                .padding(.vertical, 6)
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
                Label("Muokkaa liikettä", systemImage: "pencil")
            }
            Button(role: .destructive) {
                withAnimation { personal.hideExercise(ex.id) }
            } label: {
                Label("Piilota liike", systemImage: "eye.slash")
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
    @Environment(\.dismiss) private var dismiss
    @State private var tab: ExerciseDetailTab = .visual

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
                                Spacer()
                                if exercise.isJumpRope, let onOpen = onOpenJumpRopeTimer {
                                    Button {
                                        onOpen()
                                    } label: {
                                        Label("Ajastin", systemImage: "timer")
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

                    case .guide:
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                Image(exercise.poseAsset)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 58, height: 64)
                                Text(exercise.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(CaliTheme.fgStrong)
                            }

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

// MARK: - Carved Stone-Man ("Kivimies") 60fps Exercise Demonstrator (Zero Robot!)

struct ExerciseMotionView: View {
    let exercise: AtlasExercise

    private enum MotionKind {
        case pullUp
        case dip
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
        switch exercise.id {
        case "pullup": return .pullUp
        case "dip": return .dip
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

    // 2-bone analytical IK solver for realistic elbows & knees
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

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let smooth = CGFloat((sin(t * 2.2 - .pi * 0.5) + 1.0) * 0.5)

            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                let cx = w * 0.5

                // Stone-Man ("Kivimies") monochrome carved marble palette (OLED friendly!)
                let stoneHi = Color(white: 0.86)
                let stoneMid = Color(white: 0.56)
                let stoneDark = Color(white: 0.34)
                let stoneFar = Color(white: 0.36)
                let stoneFarDark = Color(white: 0.22)
                let wrapCloth = Color(white: 0.11)
                let wrapHighlight = Color(white: 0.24)
                let outline = Color.black.opacity(0.82)
                let equipColor = Color.white.opacity(0.32)
                let floorLine = Color.white.opacity(0.20)
                let goldAccent = CaliTheme.gold

                // Sculpted muscular tapered limb (granite gradient + subtle anatomical bulge)
                func stoneLimb(_ a: CGPoint, _ b: CGPoint, r1: CGFloat, r2: CGFloat, far: Bool = false, sleeved: Bool = false) {
                    let dx = b.x - a.x, dy = b.y - a.y
                    let len = max(1, hypot(dx, dy))
                    let nx = -dy / len, ny = dx / len
                    let mid = CGPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
                    let bulge = max(r1, r2) * 1.12

                    var p = Path()
                    p.move(to: CGPoint(x: a.x + nx * r1, y: a.y + ny * r1))
                    p.addQuadCurve(to: CGPoint(x: b.x + nx * r2, y: b.y + ny * r2),
                                   control: CGPoint(x: mid.x + nx * bulge, y: mid.y + ny * bulge))
                    p.addArc(center: b, radius: r2, startAngle: .radians(atan2(ny, nx)), endAngle: .radians(atan2(-ny, -nx)), clockwise: false)
                    p.addQuadCurve(to: CGPoint(x: a.x - nx * r1, y: a.y - ny * r1),
                                   control: CGPoint(x: mid.x - nx * bulge * 0.92, y: mid.y - ny * bulge * 0.92))
                    p.addArc(center: a, radius: r1, startAngle: .radians(atan2(-ny, -nx)), endAngle: .radians(atan2(ny, nx)), clockwise: false)
                    p.closeSubpath()

                    let c1 = sleeved ? wrapHighlight : (far ? stoneFar : stoneHi)
                    let c2 = sleeved ? wrapCloth : (far ? stoneFarDark : stoneDark)
                    ctx.fill(p, with: .linearGradient(
                        Gradient(colors: [c1, sleeved ? wrapCloth : (far ? stoneFarDark : stoneMid), c2]),
                        startPoint: CGPoint(x: mid.x + nx * r1, y: mid.y + ny * r1),
                        endPoint: CGPoint(x: mid.x - nx * r1, y: mid.y - ny * r1)
                    ))
                    ctx.stroke(p, with: .color(outline), lineWidth: 1.1)

                    // Subtle forearm sleeve wrap bands (matches Stone-Man PNG left arm sleeve!)
                    if sleeved {
                        for frac in [0.28, 0.52, 0.76] as [CGFloat] {
                            let cp = lerpPt(a, b, frac)
                            let rr = lerp(r1, r2, frac) * 0.92
                            var band = Path()
                            band.move(to: CGPoint(x: cp.x + nx * rr, y: cp.y + ny * rr))
                            band.addLine(to: CGPoint(x: cp.x - nx * rr, y: cp.y - ny * rr))
                            ctx.stroke(band, with: .color(Color.white.opacity(0.14)), lineWidth: 0.8)
                        }
                    }
                }

                // Sculpted stone foot
                func stoneFoot(_ ankle: CGPoint, facing: CGFloat, far: Bool = false) {
                    let toe = CGPoint(x: ankle.x + facing * 12, y: ankle.y + 2)
                    stoneLimb(ankle, toe, r1: 3.8, r2: 2.6, far: far)
                }

                // Clenched stone fist
                func stoneFist(_ pt: CGPoint, r: CGFloat = 4.2, far: Bool = false) {
                    let rect = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
                    ctx.fill(Path(ellipseIn: rect), with: .color(far ? stoneFar : stoneMid))
                    ctx.stroke(Path(ellipseIn: rect), with: .color(outline), lineWidth: 1.0)
                }

                // Sculpted V-taper Stone-Man front torso (pectorals, abs, draped dark waist wrap)
                func frontTorso(_ shL: CGPoint, _ shR: CGPoint, _ hipL: CGPoint, _ hipR: CGPoint) {
                    // Broad deltoid shoulders + V-taper
                    var p = Path()
                    p.move(to: shL)
                    p.addLine(to: shR)
                    p.addQuadCurve(to: hipR, control: CGPoint(x: lerp(shR.x, hipR.x, 0.45) + 3, y: lerp(shR.y, hipR.y, 0.45)))
                    p.addLine(to: hipL)
                    p.addQuadCurve(to: shL, control: CGPoint(x: lerp(shL.x, hipL.x, 0.45) - 3, y: lerp(shL.y, hipL.y, 0.45)))
                    p.closeSubpath()

                    ctx.fill(p, with: .linearGradient(
                        Gradient(colors: [stoneHi, stoneMid, stoneDark]),
                        startPoint: CGPoint(x: (shL.x + shR.x) * 0.5, y: shL.y),
                        endPoint: CGPoint(x: (hipL.x + hipR.x) * 0.5, y: hipR.y)
                    ))
                    ctx.stroke(p, with: .color(outline), lineWidth: 1.2)

                    // Sculpted pec line & linea alba / 6-pack carved shadows
                    let topMid = lerpPt(shL, shR, 0.5)
                    let botMid = lerpPt(hipL, hipR, 0.5)
                    var pec = Path()
                    let pecY = lerp(topMid.y, botMid.y, 0.30)
                    pec.move(to: CGPoint(x: lerp(shL.x, shR.x, 0.16), y: pecY))
                    pec.addQuadCurve(to: CGPoint(x: topMid.x, y: pecY + 3), control: CGPoint(x: lerp(shL.x, shR.x, 0.33), y: pecY + 5))
                    pec.addQuadCurve(to: CGPoint(x: lerp(shL.x, shR.x, 0.84), y: pecY), control: CGPoint(x: lerp(shL.x, shR.x, 0.67), y: pecY + 5))
                    ctx.stroke(pec, with: .color(Color.black.opacity(0.45)), lineWidth: 1.1)

                    var absLine = Path()
                    absLine.move(to: CGPoint(x: topMid.x, y: pecY + 3))
                    absLine.addLine(to: CGPoint(x: botMid.x, y: lerp(topMid.y, botMid.y, 0.86)))
                    ctx.stroke(absLine, with: .color(Color.black.opacity(0.35)), lineWidth: 1.0)

                    // Draped dark stone-warrior waist wrap
                    let wL = lerpPt(shL, hipL, 0.84)
                    let wR = lerpPt(shR, hipR, 0.84)
                    var wrap = Path()
                    wrap.move(to: CGPoint(x: wL.x - 1.5, y: wL.y))
                    wrap.addLine(to: CGPoint(x: wR.x + 1.5, y: wR.y))
                    wrap.addLine(to: CGPoint(x: hipR.x + 4, y: hipR.y + 14))
                    wrap.addLine(to: CGPoint(x: botMid.x, y: hipR.y + 10))
                    wrap.addLine(to: CGPoint(x: hipL.x - 4, y: hipL.y + 14))
                    wrap.closeSubpath()
                    ctx.fill(wrap, with: .linearGradient(Gradient(colors: [wrapHighlight, wrapCloth]), startPoint: wL, endPoint: CGPoint(x: hipR.x, y: hipR.y + 14)))
                    ctx.stroke(wrap, with: .color(outline), lineWidth: 1.1)
                }

                // Sculpted side-profile Stone-Man torso (chest depth, lat back curve, draped waist wrap)
                func sideTorso(_ shoulder: CGPoint, _ hip: CGPoint, chestNormalSign: CGFloat = 1) {
                    let dx = hip.x - shoulder.x, dy = hip.y - shoulder.y
                    let len = max(1, hypot(dx, dy))
                    let nx = (-dy / len) * chestNormalSign
                    let ny = (dx / len) * chestNormalSign
                    let mid = lerpPt(shoulder, hip, 0.45)

                    var p = Path()
                    p.move(to: CGPoint(x: shoulder.x + nx * 10.5, y: shoulder.y + ny * 10.5))
                    p.addQuadCurve(to: CGPoint(x: hip.x + nx * 7.5, y: hip.y + ny * 7.5),
                                   control: CGPoint(x: mid.x + nx * 11.5, y: mid.y + ny * 11.5))
                    p.addLine(to: CGPoint(x: hip.x - nx * 7.5, y: hip.y - ny * 7.5))
                    p.addQuadCurve(to: CGPoint(x: shoulder.x - nx * 9.5, y: shoulder.y - ny * 9.5),
                                   control: CGPoint(x: mid.x - nx * 8.5, y: mid.y - ny * 8.5))
                    p.closeSubpath()

                    ctx.fill(p, with: .linearGradient(
                        Gradient(colors: [stoneHi, stoneMid, stoneDark]),
                        startPoint: CGPoint(x: mid.x + nx * 10, y: mid.y + ny * 10),
                        endPoint: CGPoint(x: mid.x - nx * 10, y: mid.y - ny * 10)
                    ))
                    ctx.stroke(p, with: .color(outline), lineWidth: 1.2)

                    // Draped dark waist wrap at hip
                    let wStart = lerpPt(shoulder, hip, 0.72)
                    var wrap = Path()
                    wrap.move(to: CGPoint(x: wStart.x + nx * 8.5, y: wStart.y + ny * 8.5))
                    wrap.addLine(to: CGPoint(x: hip.x + nx * 9.5 + dx * 0.16, y: hip.y + ny * 9.5 + dy * 0.16))
                    wrap.addLine(to: CGPoint(x: hip.x - nx * 9.0 + dx * 0.16, y: hip.y - ny * 9.0 + dy * 0.16))
                    wrap.addLine(to: CGPoint(x: wStart.x - nx * 8.0, y: wStart.y - ny * 8.0))
                    wrap.closeSubpath()
                    ctx.fill(wrap, with: .linearGradient(Gradient(colors: [wrapHighlight, wrapCloth]), startPoint: wStart, endPoint: hip))
                    ctx.stroke(wrap, with: .color(outline), lineWidth: 1.0)
                }

                // Chiseled bald Stone-Man head (NO glowing robot eyes! Shadowed brow ridge & sculpted jaw!)
                func stoneHead(_ pt: CGPoint, r: CGFloat = 10.5, facing: CGFloat = 0) {
                    let rect = CGRect(x: pt.x - r * 0.84, y: pt.y - r, width: r * 1.68, height: r * 2.02)
                    let hp = Path(ellipseIn: rect)
                    ctx.fill(hp, with: .linearGradient(
                        Gradient(colors: [stoneHi, stoneMid, stoneDark]),
                        startPoint: CGPoint(x: rect.minX, y: rect.minY),
                        endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                    ))
                    ctx.stroke(hp, with: .color(outline), lineWidth: 1.2)

                    // Deep shadowed brow / eye sockets (authentic stone statue silhouette, zero robot glow!)
                    if facing == 0 {
                        var brow = Path()
                        brow.move(to: CGPoint(x: pt.x - r * 0.56, y: pt.y - r * 0.12))
                        brow.addQuadCurve(to: CGPoint(x: pt.x - r * 0.08, y: pt.y - r * 0.04),
                                          control: CGPoint(x: pt.x - r * 0.32, y: pt.y - r * 0.24))
                        brow.addLine(to: CGPoint(x: pt.x + r * 0.08, y: pt.y - r * 0.04))
                        brow.addQuadCurve(to: CGPoint(x: pt.x + r * 0.56, y: pt.y - r * 0.12),
                                          control: CGPoint(x: pt.x + r * 0.32, y: pt.y - r * 0.24))
                        brow.addQuadCurve(to: CGPoint(x: pt.x + r * 0.12, y: pt.y + r * 0.12),
                                          control: CGPoint(x: pt.x + r * 0.34, y: pt.y + r * 0.14))
                        brow.addLine(to: CGPoint(x: pt.x - r * 0.12, y: pt.y + r * 0.12))
                        brow.addQuadCurve(to: CGPoint(x: pt.x - r * 0.56, y: pt.y - r * 0.12),
                                          control: CGPoint(x: pt.x - r * 0.34, y: pt.y + r * 0.14))
                        brow.closeSubpath()
                        ctx.fill(brow, with: .color(Color.black.opacity(0.72)))
                    } else {
                        // Side profile brow shadow + jaw line
                        let eyeRect = CGRect(
                            x: facing > 0 ? pt.x + r * 0.18 : pt.x - r * 0.62,
                            y: pt.y - r * 0.20,
                            width: r * 0.44,
                            height: r * 0.24
                        )
                        ctx.fill(Path(roundedRect: eyeRect, cornerRadius: 2), with: .color(Color.black.opacity(0.68)))
                    }
                }

                func horizontalLine(_ y: CGFloat, from x0: CGFloat = 0.10, to x1: CGFloat = 0.90, color: Color = floorLine, width: CGFloat = 2.0) {
                    var p = Path()
                    p.move(to: CGPoint(x: w * x0, y: y))
                    p.addLine(to: CGPoint(x: w * x1, y: y))
                    ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }

                // Draw realistic spinning jump rope arc (behind or in front of Stone-Man)
                func drawJumpRope(handL: CGPoint, handR: CGPoint, angle: CGFloat, floorY: CGFloat, behindPass: Bool, crossed: Bool = false) {
                    let s = sin(angle) // -1 overhead, +1 underfoot
                    let isBehind = cos(angle) < 0
                    guard isBehind == behindPass else { return }

                    let topY = handL.y - 84
                    let apexY = lerp(topY, floorY + 2, (s + 1.0) * 0.5)
                    let midX = (handL.x + handR.x) * 0.5
                    let spread: CGFloat = crossed ? 26 : 44

                    var rope = Path()
                    rope.move(to: handL)
                    rope.addCurve(
                        to: handR,
                        control1: CGPoint(x: midX - spread, y: apexY),
                        control2: CGPoint(x: midX + spread, y: apexY)
                    )
                    let ropeAlpha: Double = behindPass ? 0.35 : 0.88
                    ctx.stroke(rope, with: .color(goldAccent.opacity(ropeAlpha)), style: StrokeStyle(lineWidth: behindPass ? 1.8 : 2.5, lineCap: .round))
                }

                // MARK: - 17 Exact Exercise Animations

                switch kind {
                case .pullUp:
                    let barY = h * 0.14
                    horizontalLine(barY, from: 0.14, to: 0.86, color: equipColor, width: 4.0)
                    let lift = smooth * (h * 0.25)
                    let headPt = CGPoint(x: cx, y: h * 0.43 - lift)
                    let shL = CGPoint(x: cx - 19, y: headPt.y + 15)
                    let shR = CGPoint(x: cx + 19, y: headPt.y + 15)
                    let hipL = CGPoint(x: cx - 11, y: headPt.y + 52)
                    let hipR = CGPoint(x: cx + 11, y: headPt.y + 52)
                    let handL = CGPoint(x: cx - 32, y: barY)
                    let handR = CGPoint(x: cx + 32, y: barY)
                    let elbL = solveIK(root: shL, target: handL, l1: 24, l2: 24, bendSign: -1)
                    let elbR = solveIK(root: shR, target: handR, l1: 24, l2: 24, bendSign: 1)

                    // Bent knees tucked cleanly during pull-up
                    let kneeL = CGPoint(x: cx - 13, y: hipL.y + 28)
                    let kneeR = CGPoint(x: cx + 13, y: hipR.y + 28)
                    let footL = CGPoint(x: cx - 4, y: kneeL.y + 24)
                    let footR = CGPoint(x: cx + 4, y: kneeR.y + 24)
                    stoneLimb(hipL, kneeL, r1: 7.0, r2: 5.2); stoneLimb(kneeL, footL, r1: 5.0, r2: 3.4)
                    stoneLimb(hipR, kneeR, r1: 7.0, r2: 5.2); stoneLimb(kneeR, footR, r1: 5.0, r2: 3.4)
                    frontTorso(shL, shR, hipL, hipR)
                    stoneLimb(shL, elbL, r1: 6.5, r2: 5.0); stoneLimb(elbL, handL, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneLimb(shR, elbR, r1: 6.5, r2: 5.0); stoneLimb(elbR, handR, r1: 4.8, r2: 3.8)
                    stoneFist(handL); stoneFist(handR)
                    stoneHead(headPt)

                case .dip:
                    let barY = h * 0.56
                    let fl = h * 0.90
                    horizontalLine(fl)
                    // Parallel dip bars with vertical support posts
                    var bars = Path()
                    bars.move(to: CGPoint(x: cx - 48, y: barY)); bars.addLine(to: CGPoint(x: cx + 48, y: barY))
                    bars.move(to: CGPoint(x: cx - 42, y: barY)); bars.addLine(to: CGPoint(x: cx - 42, y: fl))
                    bars.move(to: CGPoint(x: cx + 42, y: barY)); bars.addLine(to: CGPoint(x: cx + 42, y: fl))
                    ctx.stroke(bars, with: .color(equipColor), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

                    let drop = smooth * 26
                    let lean = smooth * 10
                    let hand = CGPoint(x: cx + 4, y: barY)
                    let sh = CGPoint(x: cx + 10 + lean, y: barY - 38 + drop)
                    let hip = CGPoint(x: cx - 2, y: sh.y + 38)
                    let knee = CGPoint(x: hip.x + 12, y: hip.y + 24)
                    let foot = CGPoint(x: knee.x - 20, y: knee.y + 14)
                    let elb = solveIK(root: sh, target: hand, l1: 22, l2: 22, bendSign: 1)

                    // Far arm & far leg
                    stoneLimb(CGPoint(x: sh.x - 4, y: sh.y), CGPoint(x: elb.x - 6, y: elb.y), r1: 5.8, r2: 4.5, far: true)
                    stoneLimb(CGPoint(x: elb.x - 6, y: elb.y), CGPoint(x: hand.x - 6, y: hand.y), r1: 4.5, r2: 3.5, far: true)
                    stoneLimb(hip, CGPoint(x: knee.x - 4, y: knee.y), r1: 6.8, r2: 5.0, far: true)
                    stoneLimb(CGPoint(x: knee.x - 4, y: knee.y), CGPoint(x: foot.x - 4, y: foot.y), r1: 4.8, r2: 3.4, far: true)
                    // Torso + near leg + near arm
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(hip, knee, r1: 7.2, r2: 5.2)
                    stoneLimb(knee, foot, r1: 5.0, r2: 3.5)
                    stoneLimb(sh, elb, r1: 6.4, r2: 4.8)
                    stoneLimb(elb, hand, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 8, y: sh.y - 14), facing: 1)

                case .pikePushUp:
                    let fl = h * 0.85
                    horizontalLine(fl)
                    let drop = smooth * 26
                    let hand = CGPoint(x: cx + 36, y: fl - 2)
                    let foot = CGPoint(x: cx - 50, y: fl - 2)
                    let hip = CGPoint(x: cx - 8 + smooth * 4, y: fl - 78 + drop * 0.18)
                    let sh = CGPoint(x: cx + 26 + smooth * 8, y: fl - 44 + drop)
                    let knee = lerpPt(hip, foot, 0.52)
                    let elb = solveIK(root: sh, target: hand, l1: 24, l2: 24, bendSign: 1)

                    stoneLimb(hip, CGPoint(x: knee.x - 4, y: knee.y), r1: 7.0, r2: 5.2, far: true)
                    stoneLimb(CGPoint(x: knee.x - 4, y: knee.y), CGPoint(x: foot.x - 4, y: foot.y), r1: 5.0, r2: 3.5, far: true)
                    stoneLimb(hip, knee, r1: 7.4, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.6)
                    stoneFoot(foot, facing: 1)
                    sideTorso(sh, hip, chestNormalSign: -1)
                    stoneLimb(sh, elb, r1: 6.4, r2: 4.8)
                    stoneLimb(elb, hand, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 10, y: sh.y + 13), facing: 1)

                case .pushUp:
                    let fl = h * 0.82
                    horizontalLine(fl)
                    let drop = smooth * 26
                    let foot = CGPoint(x: cx - 64, y: fl - 2)
                    let hand = CGPoint(x: cx + 44, y: fl - 2)
                    let sh = CGPoint(x: cx + 40, y: fl - 42 + drop)
                    let hip = lerpPt(foot, sh, 0.56)
                    let knee = lerpPt(foot, hip, 0.50)
                    let elb = solveIK(root: sh, target: hand, l1: 23, l2: 23, bendSign: 1)

                    // Far leg & arm
                    stoneLimb(hip, CGPoint(x: knee.x, y: knee.y - 3), r1: 6.8, r2: 5.0, far: true)
                    stoneLimb(CGPoint(x: knee.x, y: knee.y - 3), CGPoint(x: foot.x + 4, y: foot.y), r1: 4.8, r2: 3.4, far: true)
                    // Near leg + torso + near arm
                    stoneLimb(hip, knee, r1: 7.4, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.6)
                    sideTorso(sh, hip, chestNormalSign: -1)
                    stoneLimb(sh, elb, r1: 6.5, r2: 5.0)
                    stoneLimb(elb, hand, r1: 5.0, r2: 3.8, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 17, y: sh.y - 5), facing: 1)

                case .hammerCurl:
                    let fl = h * 0.89
                    horizontalLine(fl)
                    let curlL = CGFloat((sin(t * 2.4) + 1.0) * 0.5)
                    let curlR = CGFloat((sin(t * 2.4 + .pi) + 1.0) * 0.5)
                    let headPt = CGPoint(x: cx, y: fl - 122)
                    let shL = CGPoint(x: cx - 21, y: headPt.y + 18)
                    let shR = CGPoint(x: cx + 21, y: headPt.y + 18)
                    let hipL = CGPoint(x: cx - 12, y: headPt.y + 58)
                    let hipR = CGPoint(x: cx + 12, y: headPt.y + 58)
                    let kneeL = CGPoint(x: cx - 14, y: fl - 32)
                    let kneeR = CGPoint(x: cx + 14, y: fl - 32)
                    let footL = CGPoint(x: cx - 16, y: fl - 2)
                    let footR = CGPoint(x: cx + 16, y: fl - 2)

                    stoneLimb(hipL, kneeL, r1: 7.4, r2: 5.4); stoneLimb(kneeL, footL, r1: 5.2, r2: 3.6)
                    stoneLimb(hipR, kneeR, r1: 7.4, r2: 5.4); stoneLimb(kneeR, footR, r1: 5.2, r2: 3.6)
                    frontTorso(shL, shR, hipL, hipR)

                    let elbL = CGPoint(x: shL.x - 4, y: shL.y + 24)
                    let elbR = CGPoint(x: shR.x + 4, y: shR.y + 24)
                    let handL = CGPoint(x: elbL.x - 2, y: lerp(elbL.y + 22, shL.y + 5, curlL))
                    let handR = CGPoint(x: elbR.x + 2, y: lerp(elbR.y + 22, shR.y + 5, curlR))

                    // Draw dumbbells in neutral hammer grip
                    func dumbbell(_ pt: CGPoint) {
                        let db = Path(roundedRect: CGRect(x: pt.x - 5.5, y: pt.y - 8, width: 11, height: 16), cornerRadius: 2.5)
                        ctx.fill(db, with: .color(goldAccent.opacity(0.85)))
                        ctx.stroke(db, with: .color(outline), lineWidth: 1.0)
                    }

                    stoneLimb(shL, elbL, r1: 6.5, r2: 5.2)
                    stoneLimb(elbL, handL, r1: 5.0, r2: 4.0, sleeved: true)
                    dumbbell(handL)

                    stoneLimb(shR, elbR, r1: 6.5, r2: 5.2)
                    stoneLimb(elbR, handR, r1: 5.0, r2: 4.0)
                    dumbbell(handR)

                    stoneHead(headPt)

                case .ringRow:
                    let fl = h * 0.86
                    horizontalLine(fl)
                    let pull = smooth * 30
                    let ringPos = CGPoint(x: cx + 22, y: h * 0.42)
                    // Hanging gymnastic straps + ring
                    var strap = Path()
                    strap.move(to: CGPoint(x: ringPos.x, y: h * 0.04))
                    strap.addLine(to: CGPoint(x: ringPos.x, y: ringPos.y - 6))
                    ctx.stroke(strap, with: .color(equipColor), lineWidth: 2.5)
                    let ringRect = CGRect(x: ringPos.x - 6, y: ringPos.y - 6, width: 12, height: 12)
                    ctx.stroke(Path(ellipseIn: ringRect), with: .color(goldAccent.opacity(0.8)), lineWidth: 2.2)

                    let foot = CGPoint(x: cx - 58, y: fl - 2)
                    let sh = CGPoint(x: cx + 20, y: fl - 34 - pull)
                    let hip = lerpPt(foot, sh, 0.54)
                    let knee = lerpPt(foot, hip, 0.50)
                    let elb = solveIK(root: sh, target: ringPos, l1: 23, l2: 23, bendSign: 1)

                    stoneLimb(hip, knee, r1: 7.4, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.6)
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(sh, elb, r1: 6.5, r2: 5.0)
                    stoneLimb(elb, ringPos, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneFist(ringPos)
                    stoneHead(CGPoint(x: sh.x + 17, y: sh.y + 2), facing: 1)

                case .lSit:
                    let fl = h * 0.84
                    horizontalLine(fl)
                    // Low parallettes on floor
                    let pY = fl - 10
                    var par = Path()
                    par.move(to: CGPoint(x: cx - 28, y: pY)); par.addLine(to: CGPoint(x: cx + 10, y: pY))
                    par.move(to: CGPoint(x: cx - 24, y: pY)); par.addLine(to: CGPoint(x: cx - 24, y: fl))
                    par.move(to: CGPoint(x: cx + 6, y: pY)); par.addLine(to: CGPoint(x: cx + 6, y: fl))
                    ctx.stroke(par, with: .color(equipColor), style: StrokeStyle(lineWidth: 3.0, lineCap: .round))

                    // Subtle isometric core hold breath + lift
                    let lift = smooth * 5
                    let hand = CGPoint(x: cx - 8, y: pY)
                    let sh = CGPoint(x: cx - 10, y: pY - 46 - lift)
                    let hip = CGPoint(x: cx - 8, y: pY - 8 - lift)
                    let knee = CGPoint(x: hip.x + 34, y: hip.y - 2 - lift * 0.5)
                    let foot = CGPoint(x: knee.x + 34, y: knee.y - 2 - lift * 0.5)
                    let elb = lerpPt(sh, hand, 0.5)

                    // Far arm & far leg
                    stoneLimb(CGPoint(x: sh.x - 4, y: sh.y), CGPoint(x: hand.x - 4, y: hand.y), r1: 5.5, r2: 4.0, far: true)
                    stoneLimb(hip, CGPoint(x: knee.x, y: knee.y - 4), r1: 6.8, r2: 5.2, far: true)
                    stoneLimb(CGPoint(x: knee.x, y: knee.y - 4), CGPoint(x: foot.x, y: foot.y - 4), r1: 4.8, r2: 3.4, far: true)

                    // Torso + straight horizontal L-sit legs + locked near arm
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(hip, knee, r1: 7.4, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.4)
                    stoneLimb(sh, elb, r1: 6.2, r2: 4.8)
                    stoneLimb(elb, hand, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 2, y: sh.y - 15), facing: 1)

                case .hangingLegRaise:
                    let barY = h * 0.12
                    horizontalLine(barY, from: 0.18, to: 0.82, color: equipColor, width: 4.0)
                    let hand = CGPoint(x: cx - 14, y: barY)
                    let sh = CGPoint(x: cx - 14, y: barY + 38)
                    let hip = CGPoint(x: cx - 12 - smooth * 4, y: sh.y + 38)
                    let angle = smooth * (.pi * 0.64) // swings from vertical hang all the way up toward bar!
                    let legLen: CGFloat = 56
                    let knee = CGPoint(x: hip.x + sin(angle) * (legLen * 0.52), y: hip.y + cos(angle) * (legLen * 0.52))
                    let foot = CGPoint(x: hip.x + sin(angle) * legLen, y: hip.y + cos(angle) * legLen)

                    stoneLimb(hip, CGPoint(x: knee.x - 3, y: knee.y - 3), r1: 6.8, r2: 5.0, far: true)
                    stoneLimb(CGPoint(x: knee.x - 3, y: knee.y - 3), CGPoint(x: foot.x - 3, y: foot.y - 3), r1: 4.8, r2: 3.4, far: true)
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(hip, knee, r1: 7.4, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.4)
                    stoneLimb(sh, lerpPt(sh, hand, 0.5), r1: 6.0, r2: 4.8)
                    stoneLimb(lerpPt(sh, hand, 0.5), hand, r1: 4.8, r2: 3.8, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 6, y: sh.y - 12), facing: 1)

                case .pistolSquat:
                    let fl = h * 0.87
                    horizontalLine(fl)
                    let depth = smooth
                    let foot = CGPoint(x: cx - 12, y: fl - 2)
                    let hip = CGPoint(x: lerp(cx - 10, cx - 26, depth), y: lerp(fl - 66, fl - 26, depth))
                    let knee = solveIK(root: hip, target: foot, l1: 35, l2: 35, bendSign: -1)
                    let sh = CGPoint(x: hip.x + lerp(2, 16, depth), y: hip.y - 38)

                    // Free leg extended straight forward (true Pistol Squat!)
                    let freeFoot = CGPoint(x: hip.x + lerp(16, 62, depth), y: lerp(fl - 6, hip.y + 4, depth))
                    let freeKnee = lerpPt(hip, freeFoot, 0.52)

                    // Arms extended forward for counterbalance
                    let hand = CGPoint(x: sh.x + lerp(16, 42, depth), y: sh.y + lerp(24, 4, depth))
                    let elb = lerpPt(sh, hand, 0.5)

                    // Extended free leg (far)
                    stoneLimb(hip, freeKnee, r1: 6.8, r2: 5.2, far: true)
                    stoneLimb(freeKnee, freeFoot, r1: 5.0, r2: 3.4, far: true)
                    // Supporting leg + torso + arms
                    stoneLimb(hip, knee, r1: 7.6, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.6)
                    stoneFoot(foot, facing: 1)
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(sh, elb, r1: 6.0, r2: 4.6)
                    stoneLimb(elb, hand, r1: 4.6, r2: 3.6, sleeved: true)
                    stoneFist(hand)
                    stoneHead(CGPoint(x: sh.x + 4, y: sh.y - 15), facing: 1)

                case .gluteBridge:
                    let fl = h * 0.82
                    horizontalLine(fl)
                    let lift = smooth * 32
                    let sh = CGPoint(x: cx - 44, y: fl - 10)
                    let hip = CGPoint(x: cx - 4, y: fl - 10 - lift)
                    let foot = CGPoint(x: cx + 48, y: fl - 2)
                    let knee = solveIK(root: hip, target: foot, l1: 36, l2: 36, bendSign: -1)
                    let hand = CGPoint(x: cx + 8, y: fl - 4)
                    let elb = lerpPt(sh, hand, 0.5)

                    // Far leg
                    stoneLimb(hip, CGPoint(x: knee.x - 4, y: knee.y - 3), r1: 6.8, r2: 5.0, far: true)
                    stoneLimb(CGPoint(x: knee.x - 4, y: knee.y - 3), CGPoint(x: foot.x - 4, y: foot.y), r1: 4.8, r2: 3.4, far: true)
                    // Torso + near leg + arm resting on floor
                    sideTorso(sh, hip, chestNormalSign: 1)
                    stoneLimb(hip, knee, r1: 7.6, r2: 5.4)
                    stoneLimb(knee, foot, r1: 5.2, r2: 3.6)
                    stoneFoot(foot, facing: 1)
                    stoneLimb(sh, elb, r1: 5.8, r2: 4.6)
                    stoneLimb(elb, hand, r1: 4.4, r2: 3.5, sleeved: true)
                    stoneHead(CGPoint(x: sh.x - 16, y: sh.y - 1), facing: 1)

                case .burpee:
                    let fl = h * 0.86
                    horizontalLine(fl)
                    // True 4-stage burpee loop (2.8s per full rep)
                    let cycle = CGFloat((t / 2.8).truncatingRemainder(dividingBy: 1.0))

                    // Keyframe poses:
                    // P0 Standing/Jump:
                    let sFoot = CGPoint(x: cx, y: fl - 2)
                    let sKnee = CGPoint(x: cx + 4, y: fl - 32)
                    let sHip  = CGPoint(x: cx, y: fl - 64)
                    let sSh   = CGPoint(x: cx + 2, y: fl - 102)
                    let sHand = CGPoint(x: cx + 4, y: fl - 138)

                    // P1 Crouch hands on floor:
                    let cFoot = CGPoint(x: cx - 10, y: fl - 2)
                    let cKnee = CGPoint(x: cx + 10, y: fl - 24)
                    let cHip  = CGPoint(x: cx - 18, y: fl - 32)
                    let cSh   = CGPoint(x: cx + 16, y: fl - 38)
                    let cHand = CGPoint(x: cx + 24, y: fl - 2)

                    // P2 Low Plank / Push-up:
                    let pFoot = CGPoint(x: cx - 60, y: fl - 2)
                    let pKnee = CGPoint(x: cx - 32, y: fl - 8)
                    let pHip  = CGPoint(x: cx - 4, y: fl - 15)
                    let pSh   = CGPoint(x: cx + 36, y: fl - 20)
                    let pHand = CGPoint(x: cx + 40, y: fl - 2)

                    // P3 Explosive Jump (airborne!):
                    let jOff: CGFloat = 24
                    let jFoot = CGPoint(x: cx, y: fl - 2 - jOff)
                    let jKnee = CGPoint(x: cx + 2, y: fl - 32 - jOff)
                    let jHip  = CGPoint(x: cx, y: fl - 64 - jOff)
                    let jSh   = CGPoint(x: cx + 2, y: fl - 102 - jOff)
                    let jHand = CGPoint(x: cx + 4, y: fl - 142 - jOff)

                    let foot, knee, hip, sh, hand: CGPoint
                    if cycle < 0.22 {
                        let u = cycle / 0.22
                        foot = lerpPt(sFoot, cFoot, u); knee = lerpPt(sKnee, cKnee, u)
                        hip = lerpPt(sHip, cHip, u); sh = lerpPt(sSh, cSh, u); hand = lerpPt(sHand, cHand, u)
                    } else if cycle < 0.48 {
                        let u = (cycle - 0.22) / 0.26
                        foot = lerpPt(cFoot, pFoot, u); knee = lerpPt(cKnee, pKnee, u)
                        hip = lerpPt(cHip, pHip, u); sh = lerpPt(cSh, pSh, u); hand = lerpPt(cHand, pHand, u)
                    } else if cycle < 0.72 {
                        let u = (cycle - 0.48) / 0.24
                        foot = lerpPt(pFoot, cFoot, u); knee = lerpPt(pKnee, cKnee, u)
                        hip = lerpPt(pHip, cHip, u); sh = lerpPt(pSh, cSh, u); hand = lerpPt(pHand, cHand, u)
                    } else if cycle < 0.88 {
                        let u = (cycle - 0.72) / 0.16
                        foot = lerpPt(cFoot, jFoot, u); knee = lerpPt(cKnee, jKnee, u)
                        hip = lerpPt(cHip, jHip, u); sh = lerpPt(cSh, jSh, u); hand = lerpPt(cHand, jHand, u)
                    } else {
                        let u = (cycle - 0.88) / 0.12
                        foot = lerpPt(jFoot, sFoot, u); knee = lerpPt(jKnee, sKnee, u)
                        hip = lerpPt(jHip, sHip, u); sh = lerpPt(jSh, sSh, u); hand = lerpPt(jHand, sHand, u)
                    }
                    let elb = solveIK(root: sh, target: hand, l1: 22, l2: 22, bendSign: 1)

                    stoneLimb(hip, knee, r1: 7.2, r2: 5.2)
                    stoneLimb(knee, foot, r1: 5.0, r2: 3.5)
                    sideTorso(sh, hip, chestNormalSign: cycle >= 0.22 && cycle < 0.72 ? -1 : 1)
                    stoneLimb(sh, elb, r1: 6.2, r2: 4.8)
                    stoneLimb(elb, hand, r1: 4.8, r2: 3.6, sleeved: true)
                    stoneFist(hand)
                    let headOffset = (cycle >= 0.22 && cycle < 0.72) ? CGPoint(x: sh.x + 15, y: sh.y - 6) : CGPoint(x: sh.x + 2, y: sh.y - 15)
                    stoneHead(headOffset, facing: 1)

                case .mobility:
                    let fl = h * 0.88
                    horizontalLine(fl)
                    // Deep Cossack / thoracic overhead opener flow
                    let shift = CGFloat(sin(t * 1.4)) // -1 ... +1 side-to-side Cossack flow
                    let depth = abs(shift)
                    let hipCenter = CGPoint(x: cx + shift * 28, y: fl - 56 + depth * 22)
                    let shL = CGPoint(x: hipCenter.x - 19, y: hipCenter.y - 40)
                    let shR = CGPoint(x: hipCenter.x + 19, y: hipCenter.y - 40)
                    let hipL = CGPoint(x: hipCenter.x - 11, y: hipCenter.y)
                    let hipR = CGPoint(x: hipCenter.x + 11, y: hipCenter.y)

                    let footL = CGPoint(x: cx - 44, y: fl - 2)
                    let footR = CGPoint(x: cx + 44, y: fl - 2)
                    let kneeL = solveIK(root: hipL, target: footL, l1: 30, l2: 30, bendSign: 1)
                    let kneeR = solveIK(root: hipR, target: footR, l1: 30, l2: 30, bendSign: -1)

                    // Overhead thoracic reach arms
                    let reach = (1.0 - depth * 0.25)
                    let handL = CGPoint(x: shL.x - 14 - depth * 8, y: shL.y - 34 * reach)
                    let handR = CGPoint(x: shR.x + 14 + depth * 8, y: shR.y - 34 * reach)
                    let elbL = lerpPt(shL, handL, 0.5)
                    let elbR = lerpPt(shR, handR, 0.5)

                    stoneLimb(hipL, kneeL, r1: 7.4, r2: 5.4); stoneLimb(kneeL, footL, r1: 5.2, r2: 3.5)
                    stoneLimb(hipR, kneeR, r1: 7.4, r2: 5.4); stoneLimb(kneeR, footR, r1: 5.2, r2: 3.5)
                    frontTorso(shL, shR, hipL, hipR)
                    stoneLimb(shL, elbL, r1: 6.0, r2: 4.8); stoneLimb(elbL, handL, r1: 4.6, r2: 3.6, sleeved: true)
                    stoneLimb(shR, elbR, r1: 6.0, r2: 4.8); stoneLimb(elbR, handR, r1: 4.6, r2: 3.6)
                    stoneHead(CGPoint(x: hipCenter.x, y: shL.y - 16))

                case .jumpRopeBasic, .jumpRopeBoxer, .jumpRopeHighKnees, .jumpRopeCrissCross, .jumpRopeDouble:
                    let fl = h * 0.89
                    horizontalLine(fl)

                    let speed: Double = (kind == .jumpRopeDouble) ? 10.5 : (kind == .jumpRopeHighKnees ? 7.8 : 6.4)
                    let ropeAngle = CGFloat(t * speed)
                    // Jump peaks right when rope whips under feet (sin(ropeAngle) near +1)
                    let hopPhase: CGFloat = (kind == .jumpRopeDouble)
                        ? max(0, CGFloat(sin(t * speed * 0.5)))
                        : max(0, CGFloat(sin(ropeAngle)))
                    let hopHeight: CGFloat = (kind == .jumpRopeDouble) ? 26 : (kind == .jumpRopeHighKnees ? 16 : 14)
                    let lift = hopPhase * hopHeight

                    let boxerShift: CGFloat = (kind == .jumpRopeBoxer) ? CGFloat(sin(t * speed * 0.5)) * 7 : 0
                    let bodyX = cx + boxerShift
                    let headPt = CGPoint(x: bodyX, y: fl - 122 - lift)
                    let shL = CGPoint(x: bodyX - 19, y: headPt.y + 17)
                    let shR = CGPoint(x: bodyX + 19, y: headPt.y + 17)
                    let hipL = CGPoint(x: bodyX - 11, y: headPt.y + 56)
                    let hipR = CGPoint(x: bodyX + 11, y: headPt.y + 56)

                    // Arm positions (criss-cross crosses forearms on alternate cycles!)
                    let crossAmt: CGFloat = (kind == .jumpRopeCrissCross)
                        ? max(0, CGFloat(sin(t * speed * 0.5)))
                        : 0
                    let wristSpinX = CGFloat(cos(ropeAngle)) * 3.5
                    let wristSpinY = CGFloat(sin(ropeAngle)) * 3.5
                    let elbL = CGPoint(x: shL.x - 6, y: shL.y + 22)
                    let elbR = CGPoint(x: shR.x + 6, y: shR.y + 22)
                    let handL = CGPoint(
                        x: lerp(shL.x - 20, shR.x + 6, crossAmt) + wristSpinX,
                        y: shL.y + 34 + wristSpinY
                    )
                    let handR = CGPoint(
                        x: lerp(shR.x + 20, shL.x - 6, crossAmt) - wristSpinX,
                        y: shR.y + 34 + wristSpinY
                    )

                    // Behind-body pass of jump rope
                    drawJumpRope(handL: handL, handR: handR, angle: ropeAngle, floorY: fl, behindPass: true, crossed: crossAmt > 0.45)

                    // Legs tailored per jump rope style
                    let kneeL, kneeR, footL, footR: CGPoint
                    if kind == .jumpRopeHighKnees {
                        let hk = CGFloat(sin(t * speed * 0.5))
                        let liftL = max(0, hk) * 32
                        let liftR = max(0, -hk) * 32
                        kneeL = CGPoint(x: hipL.x - 2, y: hipL.y + 28 - liftL)
                        kneeR = CGPoint(x: hipR.x + 2, y: hipR.y + 28 - liftR)
                        footL = CGPoint(x: hipL.x - 2, y: min(fl - 2, kneeL.y + 28 - liftL * 0.25))
                        footR = CGPoint(x: hipR.x + 2, y: min(fl - 2, kneeR.y + 28 - liftR * 0.25))
                    } else if kind == .jumpRopeBoxer {
                        let step = CGFloat(sin(t * speed * 0.5))
                        let lLift = max(0, step) * 14
                        let rLift = max(0, -step) * 14
                        kneeL = CGPoint(x: hipL.x - 3, y: hipL.y + 30 - lLift * 0.4)
                        kneeR = CGPoint(x: hipR.x + 3, y: hipR.y + 30 - rLift * 0.4)
                        footL = CGPoint(x: hipL.x - 5, y: fl - 2 - lift - lLift)
                        footR = CGPoint(x: hipR.x + 5, y: fl - 2 - lift - rLift)
                    } else {
                        kneeL = CGPoint(x: hipL.x - 1, y: hipL.y + 30)
                        kneeR = CGPoint(x: hipR.x + 1, y: hipR.y + 30)
                        footL = CGPoint(x: hipL.x - 1, y: fl - 2 - lift)
                        footR = CGPoint(x: hipR.x + 1, y: fl - 2 - lift)
                    }

                    stoneLimb(hipL, kneeL, r1: 7.2, r2: 5.2); stoneLimb(kneeL, footL, r1: 5.0, r2: 3.4)
                    stoneLimb(hipR, kneeR, r1: 7.2, r2: 5.2); stoneLimb(kneeR, footR, r1: 5.0, r2: 3.4)
                    frontTorso(shL, shR, hipL, hipR)
                    stoneLimb(shL, elbL, r1: 6.2, r2: 4.8); stoneLimb(elbL, handL, r1: 4.6, r2: 3.6, sleeved: true)
                    stoneLimb(shR, elbR, r1: 6.2, r2: 4.8); stoneLimb(elbR, handR, r1: 4.6, r2: 3.6)
                    stoneFist(handL, r: 3.8); stoneFist(handR, r: 3.8)
                    stoneHead(headPt)

                    // Front pass of jump rope (whips visibly in front & under feet!)
                    drawJumpRope(handL: handL, handR: handR, angle: ropeAngle, floorY: fl, behindPass: false, crossed: crossAmt > 0.45)
                }
            }
        }
    }
}
