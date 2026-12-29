import Foundation

enum CaliConstants {
    static let appGroupID: String = {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.example.cali"
        let mainID = bundleID.hasSuffix(".widget")
            ? String(bundleID.dropLast(".widget".count))
            : bundleID
        return "group." + mainID
    }()
    static let sharedStateKey = "cali_shared_state_json_v1"
}

enum WorkoutType: String, CaseIterable, Codable, Identifiable {
    case push, pull, leg, legcore, core, upper, full, skill, rest, sick, miss

    var id: String { rawValue }

    var label: String {
        switch self {
        case .push: "Push"
        case .pull: "Pull"
        case .leg: "Leg"
        case .legcore: "Leg/Core"
        case .core: "Core"
        case .upper: "Upper"
        case .full: "Full"
        case .skill: "Skill"
        case .rest: "Lepo"
        case .sick: "Kipeä"
        case .miss: "Ei tehty"
        }
    }

    var cellLabel: String {
        self == .miss ? "Ei" : label
    }

    var shortLabel: String {
        switch self {
        case .push: "PUSH"
        case .pull: "PULL"
        case .leg: "LEG"
        case .legcore: "L/C"
        case .core: "CORE"
        case .upper: "UP"
        case .full: "FULL"
        case .skill: "SKL"
        case .rest: "LEPO"
        case .sick: "KIPEÄ"
        case .miss: ""
        }
    }

    var isDone: Bool {
        switch self {
        case .push, .pull, .leg, .legcore, .core, .upper, .full, .skill: true
        case .rest, .sick, .miss: false
        }
    }

    var isMiss: Bool {
        self == .miss || self == .sick
    }

    static var workoutCases: [WorkoutType] {
        [.push, .pull, .leg, .legcore, .core, .upper, .full, .skill]
    }
}

struct CaliSettings: Codable, Equatable {
    var weeklyGoal: Int = 4
    var startDate: String = CaliDate.iso(Date())
    var startNote: String = ""
    var rotation: [String] = ["push", "pull", "leg"]
    var activeSkillId: String = "hspu"

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawGoal = (try? c.decode(Int.self, forKey: .weeklyGoal)) ?? 4
        weeklyGoal = min(7, max(1, rawGoal))
        startDate = (try? c.decode(String.self, forKey: .startDate)) ?? CaliDate.iso(Date())
        startNote = (try? c.decode(String.self, forKey: .startNote)) ?? ""
        let rawRot = (try? c.decode([String].self, forKey: .rotation)) ?? ["push", "pull", "leg"]
        let validRot = rawRot.filter { WorkoutType(rawValue: $0)?.isDone == true }
        rotation = validRot.isEmpty ? ["push", "pull", "leg"] : Array(validRot.prefix(14))
        activeSkillId = (try? c.decode(String.self, forKey: .activeSkillId)) ?? "hspu"
    }
}

struct DayEntry: Codable, Equatable {
    var type: String
    var note: String = ""
    var pr: Bool = false
    var emoji: String?
    var skillId: String?
    var skillResult: String?
    var sessionLog: WorkoutSessionLog?
    var customTitle: String?
    var isFreestyle: Bool?
    var bonusMoves: [String]?

    var workoutType: WorkoutType {
        WorkoutType(rawValue: type) ?? .push
    }

    init(
        type: String,
        note: String = "",
        pr: Bool = false,
        emoji: String? = nil,
        skillId: String? = nil,
        skillResult: String? = nil,
        sessionLog: WorkoutSessionLog? = nil,
        customTitle: String? = nil,
        isFreestyle: Bool? = nil,
        bonusMoves: [String]? = nil
    ) {
        self.type = type
        self.note = note
        self.pr = pr
        self.emoji = emoji
        self.skillId = skillId
        self.skillResult = skillResult
        self.sessionLog = sessionLog
        self.customTitle = customTitle
        self.isFreestyle = isFreestyle
        self.bonusMoves = bonusMoves
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let rawType = (try? c.decode(String.self, forKey: .type)) ?? "push"
        type = WorkoutType(rawValue: rawType) != nil ? rawType : "push"
        note = String(((try? c.decode(String.self, forKey: .note)) ?? "").prefix(300))
        pr = (try? c.decode(Bool.self, forKey: .pr)) ?? false
        emoji = (try? c.decodeIfPresent(String.self, forKey: .emoji)).flatMap { $0.isEmpty ? nil : String($0.prefix(12)) }
        skillId = (try? c.decodeIfPresent(String.self, forKey: .skillId)).flatMap { $0.isEmpty ? nil : String($0.prefix(64)) }
        skillResult = (try? c.decodeIfPresent(String.self, forKey: .skillResult)).flatMap { $0.isEmpty ? nil : String($0.prefix(64)) }
        sessionLog = try? c.decodeIfPresent(WorkoutSessionLog.self, forKey: .sessionLog)
        customTitle = (try? c.decodeIfPresent(String.self, forKey: .customTitle)).flatMap { $0.isEmpty ? nil : String($0.prefix(40)) }
        let decodedFreestyle = try? c.decodeIfPresent(Bool.self, forKey: .isFreestyle)
        // Migrate legacy past done entries (without guided sessionLog) to Oma / Vapaa
        if let decodedFreestyle {
            isFreestyle = decodedFreestyle
        } else if (WorkoutType(rawValue: rawType)?.isDone ?? false) && sessionLog == nil {
            isFreestyle = true
        } else {
            isFreestyle = nil
        }
        bonusMoves = try? c.decodeIfPresent([String].self, forKey: .bonusMoves)
    }
}

// MARK: - Guided Workout Programs & Session Logs

struct WorkoutExercise: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var muscles: String = ""
    var phase: String = "main" // "warmup" | "main"
    var sets: Int = 3
    var target: String = "10"
    var holdSeconds: Int = 0
    var restSeconds: Int = 60
    var cue: String = ""

    init(
        id: String = UUID().uuidString,
        name: String,
        muscles: String = "",
        phase: String = "main",
        sets: Int = 3,
        target: String = "10",
        holdSeconds: Int = 0,
        restSeconds: Int = 60,
        cue: String = ""
    ) {
        self.id = id
        self.name = name
        self.muscles = muscles
        self.phase = phase
        self.sets = max(1, min(12, sets))
        self.target = target
        self.holdSeconds = max(0, min(600, holdSeconds))
        self.restSeconds = max(10, min(600, restSeconds))
        self.cue = cue
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = String(((try? c.decode(String.self, forKey: .name)) ?? "Liike").prefix(80))
        muscles = String(((try? c.decode(String.self, forKey: .muscles)) ?? "").prefix(120))
        let rawPhase = (try? c.decode(String.self, forKey: .phase)) ?? "main"
        phase = rawPhase == "warmup" ? "warmup" : "main"
        sets = max(1, min(12, (try? c.decode(Int.self, forKey: .sets)) ?? 3))
        target = String(((try? c.decode(String.self, forKey: .target)) ?? "10").prefix(40))
        holdSeconds = max(0, min(600, (try? c.decode(Int.self, forKey: .holdSeconds)) ?? 0))
        restSeconds = max(10, min(600, (try? c.decode(Int.self, forKey: .restSeconds)) ?? 60))
        cue = String(((try? c.decode(String.self, forKey: .cue)) ?? "").prefix(220))
    }
}

struct WorkoutProgram: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var category: String = "full"
    var level: String = "Aloittelija"
    var summary: String = ""
    var progressionNote: String = ""
    var exercises: [WorkoutExercise] = []

    var workoutType: WorkoutType {
        WorkoutType(rawValue: category) ?? .full
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        category: String = "full",
        level: String = "Aloittelija",
        summary: String = "",
        progressionNote: String = "",
        exercises: [WorkoutExercise] = []
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.level = level
        self.summary = summary
        self.progressionNote = progressionNote
        self.exercises = exercises
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        title = String(((try? c.decode(String.self, forKey: .title)) ?? "Ohjelma").prefix(80))
        let rawCat = (try? c.decode(String.self, forKey: .category)) ?? "full"
        category = WorkoutType(rawValue: rawCat) != nil ? rawCat : "full"
        level = String(((try? c.decode(String.self, forKey: .level)) ?? "Aloittelija").prefix(30))
        summary = String(((try? c.decode(String.self, forKey: .summary)) ?? "").prefix(180))
        progressionNote = String(((try? c.decode(String.self, forKey: .progressionNote)) ?? "").prefix(320))
        exercises = Array(((try? c.decode([WorkoutExercise].self, forKey: .exercises)) ?? []).prefix(25))
    }
}

struct LoggedExerciseItem: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var completedSets: Int
    var targetSets: Int
    var target: String

    init(id: String = UUID().uuidString, name: String, completedSets: Int, targetSets: Int, target: String) {
        self.id = id
        self.name = name
        self.completedSets = completedSets
        self.targetSets = targetSets
        self.target = target
    }
}

struct WorkoutSessionLog: Codable, Equatable {
    var programId: String
    var programTitle: String
    var startedAt: String
    var durationSec: Int
    var totalSetsDone: Int
    var totalRestSec: Int
    var exercises: [LoggedExerciseItem]
}

struct FocusNote: Codable, Identifiable, Equatable {
    var id: String
    var category: String = "all"
    var text: String

    init(id: String, category: String = "all", text: String) {
        self.id = id
        self.category = category
        self.text = text
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        let rawCat = (try? c.decode(String.self, forKey: .category)) ?? "all"
        category = (rawCat == "all" || WorkoutType(rawValue: rawCat) != nil) ? rawCat : "all"
        text = String(((try? c.decode(String.self, forKey: .text)) ?? "").prefix(300))
    }
}

struct SkillStep: Codable, Equatable, Identifiable {
    var id: String { "\(title)-\(target)-\(doneAt)" }
    var title: String
    var target: String = ""
    var tip: String = ""
    var done: Bool = false
    var best: String = ""
    var doneAt: String = ""

    enum CodingKeys: String, CodingKey {
        case title, target, tip, done, best, doneAt
    }

    init(title: String, target: String = "", tip: String = "", done: Bool = false, best: String = "", doneAt: String = "") {
        self.title = title
        self.target = target
        self.tip = tip
        self.done = done
        self.best = best
        self.doneAt = doneAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = String(((try? c.decode(String.self, forKey: .title)) ?? "Porras").prefix(80))
        target = String(((try? c.decode(String.self, forKey: .target)) ?? "").prefix(40))
        tip = String(((try? c.decode(String.self, forKey: .tip)) ?? "").prefix(220))
        done = (try? c.decode(Bool.self, forKey: .done)) ?? false
        best = String(((try? c.decode(String.self, forKey: .best)) ?? "").prefix(48))
        doneAt = (try? c.decode(String.self, forKey: .doneAt)) ?? ""
    }
}

struct Skill: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var category: String = "skill"
    var summary: String = ""
    var steps: [SkillStep] = []

    init(id: String, name: String, category: String = "skill", summary: String = "", steps: [SkillStep] = []) {
        self.id = id
        self.name = name
        self.category = category
        self.summary = summary
        self.steps = steps
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = String(((try? c.decode(String.self, forKey: .name)) ?? "Taito").prefix(80))
        let rawCat = (try? c.decode(String.self, forKey: .category)) ?? "skill"
        category = WorkoutType(rawValue: rawCat) != nil ? rawCat : "skill"
        summary = String(((try? c.decode(String.self, forKey: .summary)) ?? "").prefix(180))
        steps = Array(((try? c.decode([SkillStep].self, forKey: .steps)) ?? []).prefix(20))
    }
}

struct WeightEntry: Codable, Equatable, Identifiable {
    var id: String { "\(date)-\(kg)-\(note.prefix(24))" }
    var date: String
    var kg: Double
    var note: String = ""

    enum CodingKeys: String, CodingKey {
        case date, kg, note
    }

    init(date: String, kg: Double, note: String = "") {
        self.date = date
        self.kg = kg
        self.note = note
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date = (try? c.decode(String.self, forKey: .date)) ?? ""
        let rawKg = (try? c.decode(Double.self, forKey: .kg)) ?? 70.0
        kg = (min(250.0, max(30.0, rawKg)) * 10).rounded() / 10
        note = String(((try? c.decode(String.self, forKey: .note)) ?? "").prefix(1500))
    }
}

struct PhotoEntry: Codable, Identifiable, Equatable {
    var id: String
    var date: String
    var tag: String = "Kunto"
    var note: String = ""

    init(id: String, date: String, tag: String = "Kunto", note: String = "") {
        self.id = id
        self.date = date
        self.tag = tag
        self.note = note
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? ""
        date = (try? c.decode(String.self, forKey: .date)) ?? ""
        tag = String(((try? c.decode(String.self, forKey: .tag)) ?? "Kunto").prefix(24))
        note = String(((try? c.decode(String.self, forKey: .note)) ?? "").prefix(300))
    }
}

// MARK: - Editable Plan / Nutrition Models (matches web customPlan schema)

struct MealPlanItem: Codable, Identifiable, Equatable {
    var id: String
    var title: String
    var desc: String
}

struct WeeklyPlanDay: Codable, Identifiable, Equatable {
    var id: String { code }
    var code: String
    var title: String
    var detail: String
    var intensity: Int

    enum CodingKeys: String, CodingKey {
        case code, title, detail, intensity
    }
}

struct PillarItem: Codable, Identifiable, Equatable {
    var id: String { "\(cls)-\(head)" }
    var cls: String
    var head: String
    var body: String

    enum CodingKeys: String, CodingKey {
        case cls, head, body
    }
}

struct CustomPlan: Codable, Equatable {
    var meals: [MealPlanItem]?
    var tips: [String]?
    var weekly: [WeeklyPlanDay]?
    var pillars: [PillarItem]?

    var isEmpty: Bool {
        (meals == nil || meals?.isEmpty == true)
            && (tips == nil || tips?.isEmpty == true)
            && (weekly == nil || weekly?.count != 7)
            && (pillars == nil || pillars?.isEmpty == true)
    }
}

enum CaliDefaults {
    static let meals: [MealPlanItem] = [
        MealPlanItem(id: "morning", title: "🍳 Aamu", desc: "🥛 proteiinijuoma + 2–3 🥚 + iso 🥣 + 1 rkl 🥜/🫒 + 🍌"),
        MealPlanItem(id: "warm", title: "🍗 Lämmin", desc: "2✋ proteiinia + 🍚 3✊ riisiä + 1 rkl 🫒 + 2✊ 🥗"),
        MealPlanItem(id: "evening", title: "🌙 Ilta", desc: "2 🥚 tai 🥛 rahka + 🍞 1–2 + (🥑 / 🧀 / 🫒)")
    ]

    static let nutriTips: [String] = [
        "🥩 Proteiini ~1,8–2,0 g / kg",
        "💧 Vesi 2,5–3 L / pv",
        "⏱️ Sarjatauko 2–3 min voimaliikkeissä",
        "😴 Uni 7,5–9 h"
    ]

    static let weeklyPlan: [WeeklyPlanDay] = [
        WeeklyPlanDay(code: "MA", title: "Upper Body Push · Voima", detail: "Wall HSPU / Pike-punnerrukset, renkailla dipit & liukupunnerrus, erillinen keskiolkapää kumilla + puolikkaat loppuun.", intensity: 3),
        WeeklyPlanDay(code: "TI", title: "Lower Body · Jalka & Räjähtävyys", detail: "Pistol Squat (yksipuolinen), bulgarialainen kyykky / 100 kyykkyä repulla, pohkeet + hyppynaru lämmittelyksi.", intensity: 3),
        WeeklyPlanDay(code: "KE", title: "Core & Skill · Keskivartalo", detail: "L-Sit → V-Sit pidot renkailla/lattialla, 100 leg raises, dragon flag / rollaattori & käsinseisontatasapaino.", intensity: 2),
        WeeklyPlanDay(code: "TO", title: "Upper Body Pull · Selkä & Veto", detail: "Räjähtävät leuat rintaan (Muscle-Up -pohja), renkailla yläselkä & takaolkapää, Front Lever -pidot, yksipuolinen veto.", intensity: 3),
        WeeklyPlanDay(code: "PE", title: "Active Recovery · Liikkuvuus", detail: "Kevyt lenkki tai kävely, ranteiden & olkapäiden huolto, lonkankoukistajien avaus.", intensity: 1),
        WeeklyPlanDay(code: "LA", title: "Full Body · Heikot kohdat & Renkaat", detail: "Yhdistelmätreeni: yksipuoliset heikommalle puolelle, taka-/keskiolkapää, renkaat + valittu taitoharjoitus.", intensity: 2),
        WeeklyPlanDay(code: "SU", title: "Recovery · Täysi palautuminen", detail: "Rauhallinen venyttely, uni ja ruokailut kuntoon uutta viikkoa varten.", intensity: 1)
    ]

    static let pillars: [PillarItem] = [
        PillarItem(cls: "p-str", head: "⚡ 1. Voima & Taitoprogressio", body: "Tee vaativimmat liikkeet (HSPU, Muscle-Up, Front Lever, Pistol) aina treenin alussa tuoreena: 3–5 sarjaa × 3–8 puhdasta toistoa, sarjatauko 2–3 min. Etene seuraavaan portaaseen vasta kun tekniikka on täysin hallittu."),
        PillarItem(cls: "p-con", head: "🔥 2. Volyymi & Kunto (Finishers)", body: "Lopuksi puolikkaat kertaukset (partials), yksipuoliset liikkeet heikommalle puolelle, 100 kyykkyä tai 10 min hyppynaru kasvattavat työkapasiteettia ja lihaskestävyyttä ilman hermoston ylikuormitusta."),
        PillarItem(cls: "p-rec", head: "🔄 3. Palautuminen & Jatkuvuus", body: "Lihas ja jänteet vahvistuvat levossa. Kipeänä täysi tauko — parempi yksi kevyt 25–60 % päivä kuin rikkoutunut olkapää. Säännöllisyys pitkällä aikavälillä voittaa yksittäisen tappotreenin.")
    ]

    static let workoutPrograms: [WorkoutProgram] = [
        WorkoutProgram(
            id: "beginner-full-body",
            title: "Full Body — Perusvoima & Liikehallinta",
            category: "full",
            level: "Aloittelija",
            summary: "Koko kehon perusohjelma: alaraajat, työntö-, veto- ja keskivartaloketjut.",
            progressionNote: "3 kuukauden jälkeen kun tekniikka on vakaa: lisää plyometrisiä punnerruksia, leuanvetoprogressioita (eksentriset/avustetut) tai raskaampia kulmia.",
            exercises: [
                WorkoutExercise(id: "fb-w1", name: "Bodyweight Squat (Lämmittelykyykky)", muscles: "Quadriceps · Gluteus maximus · Lonkankoukistajat", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Rauhallinen liikerata, mobilisoi lonkat ja nilkat."),
                WorkoutExercise(id: "fb-w2", name: "Scapular Push-Up (Lapapunnerrus)", muscles: "Serratus anterior · Trapezius inferior", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Suorat kyynärpäät, lapojen hallittu protraktio ja retraktio."),
                WorkoutExercise(id: "fb-1", name: "Bodyweight Squat (Syväkyykky)", muscles: "Etureisi (Quadriceps) · Pakara (Gluteus maximus)", phase: "main", sets: 3, target: "12", restSeconds: 60, cue: "Jalat lantion leveydellä, neutraali ranka, reidet vähintään vaakatasoon."),
                WorkoutExercise(id: "fb-2", name: "Lateral Lunge / Cossack Squat (Sivukyykky)", muscles: "Lähentäjät (Adductors) · Gluteus medius · Quadriceps", phase: "main", sets: 3, target: "10 / puoli", restSeconds: 60, cue: "Laaja sivuttaisaskel, paino kantapäällä ja hallittu työntö takaisin."),
                WorkoutExercise(id: "fb-3", name: "Strict Push-Up (Puhdas punnerrus)", muscles: "Rintalihas (Pectoralis major) · Deltoideus anterior · Triceps", phase: "main", sets: 3, target: "10", restSeconds: 75, cue: "Kädet hartioiden leveydellä, pakara ja keskivartalo jännitettynä."),
                WorkoutExercise(id: "fb-4", name: "Pike Push-Up (Olkapääpunnerrus V-kulmassa)", muscles: "Deltoideus anterior & medialis · Triceps brachii · Ylätrapezius", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Lantio ylös V-kulmaan, laske päälaki käsien etupuolelle ja työnnä pystyyn."),
                WorkoutExercise(id: "fb-5", name: "Inverted Row / Australian Pull-Up (Vaakasoutu)", muscles: "Leveä selkälihas (Latissimus dorsi) · Rhomboideus · Biceps", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Suora vartalolinja, vedä rintalasta kohti matalaa tankoa lavat yhdessä."),
                WorkoutExercise(id: "fb-6", name: "Strict Pull-Up (Leuanveto myötäotteella)", muscles: "Latissimus dorsi · Teres major · Biceps brachii · Kyynärvarret", phase: "main", sets: 3, target: "5–8", restSeconds: 90, cue: "Täysi liikerata aktiivisesta roikunnasta leuka tangon yli."),
                WorkoutExercise(id: "fb-7", name: "Parallel Bar Dips (Nojapuudippi)", muscles: "Pectoralis major (alaosa) · Triceps brachii · Deltoideus anterior", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Hartiat alhaalla (depressio), kyynärpäät hallitusti lähellä kylkiä."),
                WorkoutExercise(id: "fb-8", name: "Prone Superman Extension (Selänojennus)", muscles: "Selän ojentajat (Erector spinae) · Gluteus maximus · Takaolkapää", phase: "main", sets: 3, target: "10", restSeconds: 45, cue: "Päinmakuulla hallittu ylä- ja alaraajojen samanaikainen nosto."),
                WorkoutExercise(id: "fb-9", name: "Forearm Hollow Plank (Kyynärlankku)", muscles: "Transversus abdominis · Rectus abdominis · Serratus", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Lantion lievä posterior tilt, tasainen hengitys ja tiukka keskivartalo."),
                WorkoutExercise(id: "fb-10", name: "Standing Calf Raise (Pohjenousu seisten)", muscles: "Gastrocnemius · Soleus (Pohjelihakset)", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Täysi plantaarifleksio ylhäällä, 2 s eksentrinen lasku alas.")
            ]
        ),
        WorkoutProgram(
            id: "push-chest-shoulders",
            title: "Push — Pectoralis, Deltoideus & Triceps",
            category: "push",
            level: "Perustaso",
            summary: "Kiertäjäkalvosinaktivointi + rinta, olkapäät, ojentajat ja keskivartalo.",
            progressionNote: "Kun puhtaat sarjat täyttyvät (3×12), lisää tempoa (3 s lasku), korotettua kulmaa tai lisäpainoa.",
            exercises: [
                WorkoutExercise(id: "pu-w1", name: "Banded Scapular Retraction Hold (Laparetraktio)", muscles: "Rhomboideus · Trapezius medius · Rotator cuff", phase: "warmup", sets: 3, target: "8 s pito", holdSeconds: 8, restSeconds: 30, cue: "Astu taaksepäin kuminauhan jännitykseen, vedä lavat yhteen ja pidä."),
                WorkoutExercise(id: "pu-w2", name: "Banded Shoulder External Rotation (Ulkokierto)", muscles: "Infraspinatus · Teres minor (Kiertäjäkalvosin)", phase: "warmup", sets: 2, target: "12 / puoli", restSeconds: 30, cue: "Kyynärpää lukittuna kylkeen 90° kulmassa, hallittu ulkokierto."),
                WorkoutExercise(id: "pu-w3", name: "Banded Shoulder Internal Rotation (Sisäkierto)", muscles: "Subscapularis (Kiertäjäkalvosin)", phase: "warmup", sets: 2, target: "12 / puoli", restSeconds: 30, cue: "Kyynärpää kylkeä vasten, vedä käsivarsi hallitusti keskiviivaa kohti."),
                WorkoutExercise(id: "pu-1", name: "Strict Push-Up (Puhdas punnerrus)", muscles: "Pectoralis major · Deltoideus anterior · Triceps brachii", phase: "main", sets: 3, target: "10", restSeconds: 75, cue: "Rinta lähes lattiaan, kyynärpäät ~45° kulmassa, vahva loppuojennus."),
                WorkoutExercise(id: "pu-2", name: "Pike Push-Up (Olkapääpunnerrus V-kulmassa)", muscles: "Deltoideus anterior & medialis · Triceps · Serratus anterior", phase: "main", sets: 3, target: "8", restSeconds: 90, cue: "Korkea lantio, painonsiirto eteenpäin olkapäiden kuormittamiseksi."),
                WorkoutExercise(id: "pu-3", name: "Unilateral Shift / Archer Push-Up (Painonsiirtopunnerrus)", muscles: "Pectoralis major · Triceps · Keskivartalon antirotaatio", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 75, cue: "Ohjaa kuorma hallitusti työkädelle lihasepätasapainon korjaamiseksi."),
                WorkoutExercise(id: "pu-4", name: "Parallel Bar Dips (Nojapuudippi)", muscles: "Pectoralis major · Triceps brachii · Deltoideus anterior", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Laskeudu olkavarsi vaakatasoon, pidä kyynärpäät lähellä vartaloa."),
                WorkoutExercise(id: "pu-5", name: "Inverted Row (Vaakasoutu)", muscles: "Latissimus dorsi · Rhomboideus · Deltoideus posterior", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Antagonistinen vetoliike olkanivelen tasapainon ylläpitoon."),
                WorkoutExercise(id: "pu-6", name: "Reverse Plank Bridge (Käänteinen lankkusilta)", muscles: "Deltoideus posterior · Gluteus maximus · Hamstrings", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Avaa etuketju ja ojennna lantio täyteen linjaan suorilla käsillä."),
                WorkoutExercise(id: "pu-7", name: "Bent-Over Rear Delt Activation (Takaolkapääaktivointi)", muscles: "Deltoideus posterior · Trapezius medius", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Kevyt etunoja, vedä kyynärpäät taakse puristaen lapoja kevyesti."),
                WorkoutExercise(id: "pu-8", name: "Bodyweight Face Pull (Kasvoveto)", muscles: "Deltoideus posterior · Infraspinatus · Trapezius", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Vedä kyynärpäät korkealla ulkokiertoon kohti kasvoja."),
                WorkoutExercise(id: "pu-9", name: "Side Forearm Plank (Sivulankku)", muscles: "Obliquus externus & internus · Gluteus medius · QL", phase: "main", sets: 3, target: "20 s / puoli", holdSeconds: 20, restSeconds: 45, cue: "Suora linja päästä nilkkoihin, lantio ylhäällä."),
                WorkoutExercise(id: "pu-10", name: "Forearm Hollow Plank (Kyynärlankku)", muscles: "Transversus abdominis · Rectus abdominis", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Keskivartalon isometrinen stabilointi treenin loppuun.")
            ]
        ),
        WorkoutProgram(
            id: "pull-back-biceps",
            title: "Pull — Latissimus, Biceps & Takaolkapäät",
            category: "pull",
            level: "Perustaso",
            summary: "Lapahallinta + pysty- ja vaakavedot, takaolkapäät sekä roikunta.",
            progressionNote: "Lisää toistoja leuanvedoissa, hidasta eksentristä vaihetta tai pidennä Active Dead Hang 45–60 sekuntiin.",
            exercises: [
                WorkoutExercise(id: "pl-w1", name: "Wall Slides (Seinäliuku)", muscles: "Serratus anterior · Trapezius inferior · Olkanivelen liikkuvuus", phase: "warmup", sets: 3, target: "10", restSeconds: 30, cue: "Selkä, kyynärpäät ja kämmenselät seinässä koko ylösliikkeen ajan."),
                WorkoutExercise(id: "pl-w2", name: "Quadruped Bird Dog (Vastakkainen ojennus)", muscles: "Erector spinae · Transversus abdominis · Gluteus maximus", phase: "warmup", sets: 3, target: "10 / puoli", restSeconds: 30, cue: "Neutraali lanneranka, vastakkaisen käden ja jalan hallittu ojennus."),
                WorkoutExercise(id: "pl-w3", name: "Scapular Push-Up (Lapapunnerrus)", muscles: "Serratus anterior · Lapaluun stabilaattorit", phase: "warmup", sets: 3, target: "10", restSeconds: 30, cue: "Aktivoi lapatuki suorilla käsivarsilla."),
                WorkoutExercise(id: "pl-1", name: "Supinated Inverted Row (Vaakasoutu vastaotteella)", muscles: "Biceps brachii · Brachialis · Latissimus dorsi · Rhomboideus", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Vastaote korostaa hauista; vedä alarinta tankoon ja laske hallitusti."),
                WorkoutExercise(id: "pl-2", name: "Strict Pull-Up (Leuanveto)", muscles: "Latissimus dorsi · Teres major · Biceps · Trapezius inferior", phase: "main", sets: 3, target: "5–8", restSeconds: 120, cue: "Aloita lapadepressiolla, vedä rinta kohti tankoa ilman heiluntaa."),
                WorkoutExercise(id: "pl-3", name: "Bodyweight Face Pull (Kasvoveto)", muscles: "Deltoideus posterior · Rhomboideus · Ulkokiertäjät", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Kyynärpäät hartialinjassa, hallittu pysäytys loppuasennossa."),
                WorkoutExercise(id: "pl-4", name: "Prone T-Y-V Raises (Lapaliikkeet vatsamakuulla)", muscles: "Deltoideus posterior · Trapezius medius & inferior", phase: "main", sets: 3, target: "8 / asento", restSeconds: 60, cue: "Peukalot ylöspäin, nosta kädet hallitusti T-, Y- ja V-linjoihin."),
                WorkoutExercise(id: "pl-5", name: "Isometric Superman Hold (Selänojennuspito)", muscles: "Erector spinae · Gluteus maximus · Deltoideus posterior", phase: "main", sets: 3, target: "20 s", holdSeconds: 20, restSeconds: 45, cue: "Tasainen jännitys koko takaketjussa ilman niskan yliojennusta."),
                WorkoutExercise(id: "pl-6", name: "Side Plank Hip Dips (Sivulankun lantionnosto)", muscles: "Obliquus externus & internus · Quadratus lumborum", phase: "main", sets: 3, target: "10 / puoli", restSeconds: 45, cue: "Hallittu lantion lasku ja nosto sivulankusta."),
                WorkoutExercise(id: "pl-7", name: "Isometric Reverse Plank Bridge (Käänteinen lankkupito)", muscles: "Deltoideus posterior · Erector spinae · Gluteus · Hamstrings", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 60, cue: "Pidä rintakehä auki ja lantio suorassa linjassa."),
                WorkoutExercise(id: "pl-8", name: "Active Dead Hang (Aktiivinen roikunta)", muscles: "Kyynärvarren koukistajat · Latissimus dorsi · Lapaluun hallinta", phase: "main", sets: 2, target: "20 s", holdSeconds: 20, restSeconds: 60, cue: "Vedä hartiat pois korvista aktiiviseen roikuntaan vahvan otteen kanssa.")
            ]
        ),
        WorkoutProgram(
            id: "leg-core-friday",
            title: "Lower & Core — Quadriceps, Gluteus & Abdominals",
            category: "legcore",
            level: "Aloittelija",
            summary: "Alaraajojen voima, pohjelihakset ja syvä keskivartalotuki.",
            progressionNote: "Siirry Bulgarian Split Squatiin tai Pistol Squat -progressioon kun 3×15 kyykyt menevät kevyesti.",
            exercises: [
                WorkoutExercise(id: "lc-w1", name: "Assisted Bodyweight Squat (Avustettu syväkyykky)", muscles: "Quadriceps · Gluteus · Lonkan ja nilkan liikkuvuus", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Kevyt lämmittely polvi- ja lonkkanivelille."),
                WorkoutExercise(id: "lc-w2", name: "Standing Hip Flexor Knee Raises (Polvennosto)", muscles: "Iliopsoas · Rectus femoris · Alavatsa", phase: "warmup", sets: 2, target: "12 / puoli", restSeconds: 30, cue: "Aktiivinen lonkan koukistus ilman alaselän pyöristymistä."),
                WorkoutExercise(id: "lc-w3", name: "Static Hamstring Stretch (Takareiden venytys)", muscles: "Biceps femoris · Semitendinosus (Takareisi)", phase: "warmup", sets: 2, target: "20 s / puoli", holdSeconds: 20, restSeconds: 20, cue: "Rauhallinen venytys pitkä selkä säilyttäen."),
                WorkoutExercise(id: "lc-w4", name: "Cat-Cow Spinal Mobilization (Rangan mobilisointi)", muscles: "Rintaranka · Lanneranka · Erector spinae", phase: "warmup", sets: 3, target: "8", restSeconds: 20, cue: "Hengityksen tahtiin vuorotellen fleksio ja ekstensio."),
                WorkoutExercise(id: "lc-1", name: "Bodyweight Squat (Syväkyykky)", muscles: "Quadriceps · Gluteus maximus · Adductors", phase: "main", sets: 3, target: "12", restSeconds: 75, cue: "Polvet varpaiden linjassa, hallittu lasku ja räjähtävä nousu."),
                WorkoutExercise(id: "lc-2", name: "Lateral Lunge / Cossack Squat (Sivukyykky)", muscles: "Adductors · Gluteus medius · Quadriceps", phase: "main", sets: 3, target: "10 / puoli", restSeconds: 60, cue: "Leveä askel sivulle, rintakehä pystyssä."),
                WorkoutExercise(id: "lc-3", name: "Standing Calf Raise (Pohjenousu)", muscles: "Gastrocnemius · Soleus", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Täysi ojennus päkiöillä ja hidas hallittu lasku."),
                WorkoutExercise(id: "lc-4", name: "Forearm Hollow Plank (Kyynärlankku)", muscles: "Transversus abdominis · Rectus abdominis", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Suora vartalolinja päästä varpaisiin, aktiivinen vatsatuki."),
                WorkoutExercise(id: "lc-5", name: "Plank Oblique Knee Tuck (Lankun sivupolvennosto)", muscles: "Obliquus externus & internus · Iliopsoas", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 45, cue: "Nosta polvi sivukautta kohti kyynärpäätä/vatsaa hallitusti (tai tee lantionlaskut)."),
                WorkoutExercise(id: "lc-6", name: "Bicycle Crunch (Ristikkäinen vatsarutistus)", muscles: "Obliquus · Rectus abdominis", phase: "main", sets: 3, target: "20 (10 / puoli)", restSeconds: 45, cue: "Kierrä rintarankaa kohti nousevaa polvea vetämättä niskaa."),
                WorkoutExercise(id: "lc-7", name: "Pause Superman Extension (Selänojennus 2 s pidolla)", muscles: "Erector spinae · Gluteus maximus", phase: "main", sets: 3, target: "10", restSeconds: 45, cue: "Nosta kädet ja jalat yhtaikaa, pidä 2 sekunnin huippujännitys."),
                WorkoutExercise(id: "lc-8", name: "Reverse Crunch (Alavatsan lantionnosto)", muscles: "Rectus abdominis (alaosa) · Transversus abdominis", phase: "main", sets: 3, target: "12", restSeconds: 45, cue: "Rullaa lantio irti alustasta hallitusti ilman heilautusta.")
            ]
        ),
        WorkoutProgram(
            id: "upper-rear-delts",
            title: "Upper Body — Ylävartalo & Takaolkapäät",
            category: "upper",
            level: "Perustaso",
            summary: "Tasapainoinen ylävartalon työntö–veto-ohjelma takaolkapääpainotuksella.",
            progressionNote: "Pidä 90–120 s sarjatauko raskaissa leuoissa ja dipeissä maksimaalisen voimantuoton takaamiseksi.",
            exercises: [
                WorkoutExercise(id: "up-w1", name: "Wall Slides (Seinäliuku)", muscles: "Serratus anterior · Trapezius inferior", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Avaa rintaranka ja olkanivelet ennen kuormitusta."),
                WorkoutExercise(id: "up-w2", name: "Scapular Push-Up (Lapapunnerrus)", muscles: "Serratus anterior · Lapaluun hallinta", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Aktivoi lapatuki suorilla käsillä."),
                WorkoutExercise(id: "up-1", name: "Unilateral Shift / Archer Push-Up", muscles: "Pectoralis major · Triceps brachii · Keskivartalo", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 75, cue: "Painonsiirto heikommalle puolelle tasapainoiseen voimantuottoon."),
                WorkoutExercise(id: "up-2", name: "Reverse Plank Bridge (Käänteinen lankkusilta)", muscles: "Deltoideus posterior · Gluteus maximus · Hamstrings", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Nosta lantio ylös suorilla käsillä avaten etuketjua."),
                WorkoutExercise(id: "up-3", name: "Pike Push-Up (Olkapääpunnerrus V-kulmassa)", muscles: "Deltoideus anterior & medialis · Triceps", phase: "main", sets: 3, target: "8", restSeconds: 90, cue: "Hallittu lasku ja pystysuora työntö."),
                WorkoutExercise(id: "up-4", name: "Inverted Row (Vaakasoutu)", muscles: "Latissimus dorsi · Rhomboideus · Biceps", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Vedä rinta tankoon lavat tiukasti yhteen."),
                WorkoutExercise(id: "up-5", name: "Strict Pull-Up (Leuanveto)", muscles: "Latissimus dorsi · Teres major · Biceps brachii", phase: "main", sets: 3, target: "5–8", restSeconds: 90, cue: "Täysi hallittu veto ja kontrolloitu lasku."),
                WorkoutExercise(id: "up-6", name: "Bodyweight Face Pull (Kasvoveto)", muscles: "Deltoideus posterior · Infraspinatus · Trapezius", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Kyynärpäät korkealla, ulkokierto lopussa."),
                WorkoutExercise(id: "up-7", name: "Parallel Bar Dips (Nojapuudippi)", muscles: "Pectoralis major · Triceps brachii · Deltoideus anterior", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Kyynärpäät lähellä kylkiä, hallittu syvyys."),
                WorkoutExercise(id: "up-8", name: "Side Forearm Plank (Sivulankku)", muscles: "Obliquus · Gluteus medius · Quadratus lumborum", phase: "main", sets: 3, target: "20 s / puoli", holdSeconds: 20, restSeconds: 45, cue: "Vartalo suorassa linjassa kyynärpään varassa.")
            ]
        ),
        WorkoutProgram(
            id: "jumprope-conditioning",
            title: "Hyppynaru — Kunto, Pohkeet & Rytmi",
            category: "full",
            level: "Kaikki tasot",
            summary: "Räjähtävä hyppynaruharjoitus: lämmittely, perusrytmi, boxer step, korkeat polvet ja tuplahypyt.",
            progressionNote: "Pidennä erät 2–3 minuuttiin ja lyhennä taukoja 30 sekuntiin kun pohkeet ja nilkat ovat tottuneet.",
            exercises: [
                WorkoutExercise(id: "jr-w1", name: "Nilkka- & pohjelämmittely (Ankle Bounces)", muscles: "Gastrocnemius · Soleus · Tibialis anterior", phase: "warmup", sets: 2, target: "30 s", holdSeconds: 30, restSeconds: 20, cue: "Kevyet joustavat päkiäpomput ilman narua, ranteet lämpimiksi."),
                WorkoutExercise(id: "jr-1", name: "Hyppynaru — Perushyppy (Two-Foot Bounce)", muscles: "Gastrocnemius · Soleus · Kyynärvarret · Deltoideus", phase: "main", sets: 3, target: "1:00", holdSeconds: 60, restSeconds: 30, cue: "Kyynärpäät lähellä kylkiä, pyöritä narua ranteilla, matala 2–3 cm hyppy."),
                WorkoutExercise(id: "jr-2", name: "Hyppynaru — Vuorojalka (Boxer Step)", muscles: "Pohkeet · Etureidet · Koordinaatio", phase: "main", sets: 3, target: "1:30", holdSeconds: 90, restSeconds: 30, cue: "Siirrä painoa rennosti jalalta toiselle nyrkkeilijärytmissä."),
                WorkoutExercise(id: "jr-3", name: "Hyppynaru — Korkeat polvet (High Knees)", muscles: "Lonkankoukistajat · Etureidet · Keskivartalo · Kunto", phase: "main", sets: 3, target: "40 s", holdSeconds: 40, restSeconds: 35, cue: "Nosta polvet terävästi lantion tasolle ja pidä naru nopeana."),
                WorkoutExercise(id: "jr-4", name: "Hyppynaru — Ristihyppy (Criss-Cross)", muscles: "Deltoideus · Kyynärvarret · Pohkeet · Ketteryys", phase: "main", sets: 3, target: "45 s", holdSeconds: 45, restSeconds: 30, cue: "Risti kädet vyötärön tasolla ja avaa takaisin rytmissä."),
                WorkoutExercise(id: "jr-5", name: "Hyppynaru — Tuplahyppy (Double Under)", muscles: "Pohkeet · Pakarat · Keskivartalo · Räjähtävyys", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Korkeampi suora hyppy ja kaksi terävää rannepyöräytystä ilmassa.")
            ]
        )
    ]

    static let skills: [Skill] = [
        Skill(
            id: "hspu",
            name: "Handstand Push-Up (HSPU)",
            category: "push",
            summary: "Pystypunnerrus käsilläseisonnasta — vahvat olkapäät, ojentajat ja tasapaino.",
            steps: [
                SkillStep(title: "Pike-punnerrus lattialla", target: "3 × 10", tip: "Nojaa eteenpäin niin että pää laskeutuu käsien etupuolelle kolmioksi."),
                SkillStep(title: "Korotettu pike-punnerrus", target: "3 × 8", tip: "Jalat penkillä tai laatikolla, lantio mahdollisimman suoraan käsien päällä."),
                SkillStep(title: "Seinäkäsinseisonta (vatsa seinään)", target: "3 × 40 s", tip: "Työnnä olkapäät ylös korviin, pidä keskivartalo tiukkana ja lantio suorana."),
                SkillStep(title: "Negatiivinen seinä-HSPU", target: "3 × 5 (4 s lasku)", tip: "Hidas hallittu lasku pää tyynyn/maton päälle, jalka seinää vasten."),
                SkillStep(title: "Täysi seinä-HSPU", target: "3 × 6", tip: "Puhdas pystypunnerrus seinää vasten ilman vauhtipotkua."),
                SkillStep(title: "Vapaa Handstand Push-Up", target: "3 × 3", tip: "Tasapaino sormenpäillä, hallittu lasku ja lukitus ylhäällä.")
            ]
        ),
        Skill(
            id: "muscle-up",
            name: "Muscle-Up",
            category: "pull",
            summary: "Räjähtävä leuanveto ja siirtymä tangon päälle dippiin.",
            steps: [
                SkillStep(title: "Tiukat leuanvedot", target: "3 × 10", tip: "Täysi liikerata alhaalta roikunnasta leuka selvästi tangon yli."),
                SkillStep(title: "Räjähtävät leuat rintaan", target: "3 × 6", tip: "Vedä mahdollisimman nopeasti rintakehä tai alarinta tankoon kiinni."),
                SkillStep(title: "Suorat tankodipit", target: "3 × 10", tip: "Nojaa eteenpäin tangon päällä ja punnerra rinta alas tankoon."),
                SkillStep(title: "Negatiivinen / kuminauha-siirtymä", target: "3 × 5", tip: "Harjoittele ranteiden nopeaa kääntöä tangon päälle rinnan korkeudelta."),
                SkillStep(title: "Puhdas Muscle-Up", target: "1–3 toistoa", tip: "Räjähtävä veto hieman tangon edestä ja terävä siirtymä päälle.")
            ]
        ),
        Skill(
            id: "pistol-squat",
            name: "Pistol Squat → Painotettu",
            category: "leg",
            summary: "Yhden jalan syväkyykky — jalkavoima, tasapaino ja nilkan liikkuvuus.",
            steps: [
                SkillStep(title: "Bulgarialainen kyykky", target: "3 × 10 / jalka", tip: "Hallittu lasku ja vahva ponnistus etujalan kautta."),
                SkillStep(title: "Box pistol penkille", target: "3 × 8 / jalka", tip: "Istahda kevyesti penkille yhdellä jalalla ja nouse takaisin ilman heilahdusta."),
                SkillStep(title: "Tuettu / negatiivinen pistol", target: "3 × 6 / jalka", tip: "Hidas hallittu lasku pohjaan yhdellä jalalla."),
                SkillStep(title: "Vapaa Pistol Squat", target: "3 × 6 / jalka", tip: "Vapaa jalka suorana edessä, kantapää maassa koko liikkeen ajan."),
                SkillStep(title: "Painotettu Pistol Squat / Dragon Squat", target: "3 × 5 / jalka", tip: "Lisää reppu/kahvakuula tai etene Dragon Squatiin.")
            ]
        ),
        Skill(
            id: "l-sit",
            name: "L-Sit → V-Sit",
            category: "skill",
            summary: "Staattinen keskivartalo-, lonkankoukistaja- ja lapatukivoima.",
            steps: [
                SkillStep(title: "L-sit tuki (jalat maassa)", target: "3 × 30 s", tip: "Paina olkapäät vahvasti alas pois korvista, kädet täysin suorina."),
                SkillStep(title: "Tuck L-Sit (polvet koukussa)", target: "3 × 20 s", tip: "Nosta lantio ja polvet ilmaan lattialla tai paralleteilla."),
                SkillStep(title: "Yhden jalan L-Sit", target: "3 × 15 s / puoli", tip: "Toinen jalka suorana eteen, toinen koukussa — vaihda puolia."),
                SkillStep(title: "Täysi L-Sit", target: "3 × 20 s", tip: "Molemmat jalat suorina ja yhdessä, nilkat ojennettuina."),
                SkillStep(title: "V-Sit", target: "3 × 10 s", tip: "Nosta jalkoja yli 90 asteen kulmaan työntämällä lantiota eteen.")
            ]
        ),
        Skill(
            id: "front-lever",
            name: "Front Lever",
            category: "pull",
            summary: "Vaakatasopito tangosta suorilla käsillä — yläselän ja keskivartalon huippuliike.",
            steps: [
                SkillStep(title: "Tuck Front Lever", target: "3 × 20 s", tip: "Selkä vaakasuorassa, kädet täysin lukittuina suoriksi, polvet rintaan."),
                SkillStep(title: "Advanced Tuck Front Lever", target: "3 × 15 s", tip: "Avaa lantiota 90 asteeseen niin että selkä pysyy täysin tasaisena."),
                SkillStep(title: "Yhden jalan Front Lever", target: "3 × 12 s", tip: "Toinen jalka suorana, toinen koukussa — pidä lantio suorassa linjassa."),
                SkillStep(title: "Straddle Front Lever", target: "3 × 10 s", tip: "Molemmat jalat suorina haara-asennossa, lavat vahvasti alhaalla."),
                SkillStep(title: "Täysi Front Lever", target: "3 × 8 s", tip: "Koko keho suorana vaakalinjana tangon alla.")
            ]
        ),
        Skill(
            id: "planche",
            name: "Planche",
            category: "push",
            summary: "Vaakatasopito suorilla käsillä lattialla — etuolkapäiden ja ranteiden kuningasliike.",
            steps: [
                SkillStep(title: "Planche lean", target: "3 × 30 s", tip: "Punnerrusasennossa nojaa olkapäät pitkälle ranteiden ohi, lavat eteen työnnettynä."),
                SkillStep(title: "Frog stand / Crow pose", target: "3 × 30 s", tip: "Harjoittele etunojaa ja tasapainoa käsien päällä."),
                SkillStep(title: "Tuck Planche", target: "3 × 15 s", tip: "Kädet lukittuina suoriksi, polvet rintaan ja lantio olkapäiden tasolle."),
                SkillStep(title: "Advanced Tuck Planche", target: "3 × 12 s", tip: "Suorista alaselkää ja työnnä polvia hieman taaksepäin."),
                SkillStep(title: "Straddle Planche", target: "3 × 8 s", tip: "Jalat suorina haara-asennossa, vahva etunoja koko pidon ajan.")
            ]
        ),
        Skill(
            id: "human-flag",
            name: "Human Flag",
            category: "skill",
            summary: "Sivuttaispito pystytolpassa — äärimmäinen kylki-, olkapää- ja puristusvoima.",
            steps: [
                SkillStep(title: "Sivulankku & pystytuki", target: "3 × 40 s / puoli", tip: "Alakäsi työntää suoraan alas, yläkäsi vetää."),
                SkillStep(title: "Vertical Flag (jalat ylös)", target: "3 × 15 s", tip: "Keho lähes pystysuorassa tolpan vieressä, opettele työntö–veto-linja."),
                SkillStep(title: "Tuck Human Flag", target: "3 × 10 s", tip: "Laske lantio vaakatasoon polvet koukussa."),
                SkillStep(title: "Straddle Human Flag", target: "3 × 8 s", tip: "Avaa jalat haara-asentoon vaakatasossa."),
                SkillStep(title: "Täysi Human Flag", target: "5–8 s", tip: "Jalat yhdessä, koko keho täysin suorana vaakatasossa.")
            ]
        )
    ]
}

struct BodyMetrics: Codable, Equatable {
    var heightCm: Double?
    var bodyFatPct: Double?
    var neckCm: Double?
    var chestCm: Double?
    var waistCm: Double?
    var hipsCm: Double?
    var bicepsLeftCm: Double?
    var bicepsRightCm: Double?
    var thighLeftCm: Double?
    var thighRightCm: Double?
    var calfLeftCm: Double?
    var calfRightCm: Double?
    var updatedAt: String?
}

struct CaliState: Codable, Equatable {
    var version: Int = 1
    var updatedAt: Int64 = 0
    var settings: CaliSettings = CaliSettings()
    var focusNotes: [FocusNote] = []
    var monthNotes: [String: String] = [:]
    var nutritionLog: [String: [String: Bool]] = [:]
    var photos: [PhotoEntry] = []
    var weights: [WeightEntry] = []
    var days: [String: DayEntry] = [:]
    var skills: [Skill] = []
    var customPlan: CustomPlan?
    var workoutPrograms: [WorkoutProgram]?
    var bodyMetrics: BodyMetrics?

    init() {}

    static func freshDefault() -> CaliState {
        var s = CaliState()
        s.settings = CaliSettings()
        s.skills = CaliDefaults.skills
        return s
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = (try? c.decode(Int.self, forKey: .version)) ?? 1
        updatedAt = (try? c.decode(Int64.self, forKey: .updatedAt)) ?? 0
        settings = (try? c.decode(CaliSettings.self, forKey: .settings)) ?? CaliSettings()
        focusNotes = (try? c.decode([FocusNote].self, forKey: .focusNotes)) ?? []
        monthNotes = (try? c.decode([String: String].self, forKey: .monthNotes)) ?? [:]
        nutritionLog = (try? c.decode([String: [String: Bool]].self, forKey: .nutritionLog)) ?? [:]
        photos = (try? c.decode([PhotoEntry].self, forKey: .photos)) ?? []
        weights = (try? c.decode([WeightEntry].self, forKey: .weights)) ?? []
        days = (try? c.decode([String: DayEntry].self, forKey: .days)) ?? [:]
        skills = (try? c.decode([Skill].self, forKey: .skills)) ?? []
        customPlan = try? c.decodeIfPresent(CustomPlan.self, forKey: .customPlan)
        workoutPrograms = try? c.decodeIfPresent([WorkoutProgram].self, forKey: .workoutPrograms)
        bodyMetrics = try? c.decodeIfPresent(BodyMetrics.self, forKey: .bodyMetrics)
        enrichDefaultSkillSteps()
    }

    private mutating func enrichDefaultSkillSteps() {
        // Insert granular intermediate steps between Wall HSPU and Free HSPU if not yet present
        if let idx = skills.firstIndex(where: { $0.id == "hspu" || $0.name.localizedCaseInsensitiveContains("Handstand Push-Up") }) {
            var steps = skills[idx].steps
            if let freeIdx = steps.firstIndex(where: { $0.title.localizedCaseInsensitiveContains("Vapaa Handstand") }) {
                var insertAt = freeIdx
                if !steps.contains(where: { $0.title.localizedCaseInsensitiveContains("Yksi jalka seinää") }) {
                    steps.insert(
                        SkillStep(
                            title: "Yksi jalka seinää vasten -HSPU",
                            target: "3 × 4–5",
                            tip: "Pidä vain toisen jalan varpaat kevyesti seinässä tasapainon tukena."
                        ),
                        at: insertAt
                    )
                    insertAt += 1
                }
                if !steps.contains(where: { $0.title.localizedCaseInsensitiveContains("Vapaa käsinseisonta") }) {
                    steps.insert(
                        SkillStep(
                            title: "Vapaa käsinseisonta (15–30 s)",
                            target: "3 × 20 s",
                            tip: "Tasapaino sormenpäillä ilman seinää ennen vapaata punnerrusta."
                        ),
                        at: insertAt
                    )
                }
                skills[idx].steps = steps
            }
        }
    }

    var activeWorkoutPrograms: [WorkoutProgram] {
        if let custom = workoutPrograms, !custom.isEmpty { return custom }
        return CaliDefaults.workoutPrograms
    }

    func program(matching type: WorkoutType) -> WorkoutProgram? {
        let list = activeWorkoutPrograms
        if let exact = list.first(where: { $0.category == type.rawValue }) { return exact }
        if type == .leg || type == .core {
            if let lc = list.first(where: { $0.category == WorkoutType.legcore.rawValue }) { return lc }
        }
        return list.first
    }

    func nextRecommendedWorkout() -> WorkoutType {
        let rot = settings.rotation.isEmpty ? ["push", "pull", "leg"] : settings.rotation
        for key in days.keys.sorted(by: >) {
            if let t = days[key]?.type, let idx = rot.firstIndex(of: t) {
                let nextRaw = rot[(idx + 1) % rot.count]
                return WorkoutType(rawValue: nextRaw) ?? .push
            }
        }
        return WorkoutType(rawValue: rot[0]) ?? .push
    }

    var activeSkill: Skill? {
        skills.first(where: { $0.id == settings.activeSkillId }) ?? skills.first
    }

    var activeMeals: [MealPlanItem] {
        if let m = customPlan?.meals, !m.isEmpty { return m }
        return CaliDefaults.meals
    }

    var activeTips: [String] {
        if let t = customPlan?.tips, !t.isEmpty { return t }
        return CaliDefaults.nutriTips
    }

    var activeWeeklyPlan: [WeeklyPlanDay] {
        if let w = customPlan?.weekly, w.count == 7 { return w }
        return CaliDefaults.weeklyPlan
    }

    var activePillars: [PillarItem] {
        if let p = customPlan?.pillars, !p.isEmpty { return p }
        return CaliDefaults.pillars
    }
}
