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
        sessionLog: WorkoutSessionLog? = nil
    ) {
        self.type = type
        self.note = note
        self.pr = pr
        self.emoji = emoji
        self.skillId = skillId
        self.skillResult = skillResult
        self.sessionLog = sessionLog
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
    }
}

// MARK: - Guided Workout Programs & Session Logs

struct WorkoutExercise: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var phase: String = "main" // "warmup" | "main"
    var sets: Int = 3
    var target: String = "10"
    var holdSeconds: Int = 0
    var restSeconds: Int = 60
    var cue: String = ""

    init(
        id: String = UUID().uuidString,
        name: String,
        phase: String = "main",
        sets: Int = 3,
        target: String = "10",
        holdSeconds: Int = 0,
        restSeconds: Int = 60,
        cue: String = ""
    ) {
        self.id = id
        self.name = name
        self.phase = phase
        self.sets = max(1, min(12, sets))
        self.target = target
        self.holdSeconds = max(0, min(600, holdSeconds))
        self.restSeconds = max(10, min(300, restSeconds))
        self.cue = cue
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = String(((try? c.decode(String.self, forKey: .name)) ?? "Liike").prefix(80))
        let rawPhase = (try? c.decode(String.self, forKey: .phase)) ?? "main"
        phase = rawPhase == "warmup" ? "warmup" : "main"
        sets = max(1, min(12, (try? c.decode(Int.self, forKey: .sets)) ?? 3))
        target = String(((try? c.decode(String.self, forKey: .target)) ?? "10").prefix(40))
        holdSeconds = max(0, min(600, (try? c.decode(Int.self, forKey: .holdSeconds)) ?? 0))
        restSeconds = max(10, min(300, (try? c.decode(Int.self, forKey: .restSeconds)) ?? 60))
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
            title: "Full Body — Aloittelijan peruskaava",
            category: "full",
            level: "Aloittelija",
            summary: "Koko kehon selkeä perusohjelma (jalat, työntö, veto ja keskivartalo).",
            progressionNote: "3 kuukauden jälkeen kun perusliikkeet sujuvat: lisää räjähtäviä punnerruksia, leuanvetoprogressioita (negatiiviset tai kuminauha) tai pidempiä sarjoja.",
            exercises: [
                WorkoutExercise(id: "fb-w1", name: "Kevyet kyykyt (lämmittely)", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Rauhallinen tahti, avaa lonkat ja nilkat."),
                WorkoutExercise(id: "fb-w2", name: "Scapular Push-Ups", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Suorat kädet, vedä lapaluut yhteen ja työnnä erilleen."),
                WorkoutExercise(id: "fb-1", name: "Kyykyt", phase: "main", sets: 3, target: "12", restSeconds: 60, cue: "Jalat lantion leveydellä, selkä suorana, reidet lattian suuntaisiksi."),
                WorkoutExercise(id: "fb-2", name: "Sivukyykyt", phase: "main", sets: 3, target: "10 / jalka", restSeconds: 60, cue: "Astu sivulle, laskeudu hallitusti kyykkyyn ja ponnista takaisin."),
                WorkoutExercise(id: "fb-3", name: "Punnerrukset", phase: "main", sets: 3, target: "10", restSeconds: 75, cue: "Kädet hartioiden leveydellä, vartalo suorassa linjassa."),
                WorkoutExercise(id: "fb-4", name: "Pike-punnerrus (Peak Push-Up)", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Lantio ylös V-asentoon, laske pää hallitusti kohti lattiaa ja työnnä ylös."),
                WorkoutExercise(id: "fb-5", name: "Tankoveto (Australian Pull-Up)", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Matala tanko tai tukeva pöytä — vedä rinta vaakatasosta tankoa kohti."),
                WorkoutExercise(id: "fb-6", name: "Leuanveto", phase: "main", sets: 3, target: "5–8", restSeconds: 90, cue: "Täysi liikerata. Tarvittaessa kuminauha tai hidas negatiivinen lasku."),
                WorkoutExercise(id: "fb-7", name: "Dipit", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Pidä kyynärpäät hallitusti lähellä kylkiä ja hartiat alhaalla."),
                WorkoutExercise(id: "fb-8", name: "Superman-nosto", phase: "main", sets: 3, target: "10", restSeconds: 45, cue: "Makaa vatsallaan, nosta kädet ja jalat samanaikaisesti."),
                WorkoutExercise(id: "fb-9", name: "Lankku", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Vartalo suorassa linjassa päästä varpaisiin, keskivartalo tiukkana."),
                WorkoutExercise(id: "fb-10", name: "Pohjenousut", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Nouse päkiöille ylös ja laske kantapäät hitaasti alas.")
            ]
        ),
        WorkoutProgram(
            id: "push-chest-shoulders",
            title: "Rinta & Olkapäät (Push)",
            category: "push",
            level: "Perustaso",
            summary: "Kiertäjäkalvosinlämmittely + rinta, olkapäät, ojentajat ja keskivartalo.",
            progressionNote: "Kun punnerrukset ja dipit menevät puhtaasti 3×12, siirry vaikeampiin kulmiin tai lisäpainoon.",
            exercises: [
                WorkoutExercise(id: "pu-w1", name: "Kuminauha lapaveto taaksepäin", phase: "warmup", sets: 3, target: "8 s pito", holdSeconds: 8, restSeconds: 30, cue: "Astu taaksepäin jännitykseen, vedä lapaluut yhteen ja pidä."),
                WorkoutExercise(id: "pu-w2", name: "Olkapään ulkokierto (kuminauha)", phase: "warmup", sets: 2, target: "12 / puoli", restSeconds: 30, cue: "Kyynärpää lähellä kylkeä, käännä käsivartta hallitusti ulospäin."),
                WorkoutExercise(id: "pu-w3", name: "Olkapään sisäkierto (kuminauha)", phase: "warmup", sets: 2, target: "12 / puoli", restSeconds: 30, cue: "Kyynärpää kylkeä vasten, vedä käsivartta hallitusti sisäänpäin."),
                WorkoutExercise(id: "pu-1", name: "Normaalit punnerrukset", phase: "main", sets: 3, target: "10", restSeconds: 75, cue: "Kädet hartioiden leveydellä, aktivoi rintalihakset."),
                WorkoutExercise(id: "pu-2", name: "Pike-punnerrus (Peak Push-Up)", phase: "main", sets: 3, target: "8", restSeconds: 90, cue: "Lantio ylös V-asentoon, painotus olkapäille."),
                WorkoutExercise(id: "pu-3", name: "Yksipuoliset punnerrukset", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 75, cue: "Siirrä enemmän painoa heikommalle kädelle tasapainoisen kehityksen vuoksi."),
                WorkoutExercise(id: "pu-4", name: "Dipit", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Kyynärpäät lähellä kylkiä, vahvistaa ojentajia ja rintaa."),
                WorkoutExercise(id: "pu-5", name: "Tankoveto (Australian Pull-Up)", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Tukee yläselkää ja tasapainottaa työntöliikkeitä."),
                WorkoutExercise(id: "pu-6", name: "Reverse Plank Bridge", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Selinmakuulta nosta lantio ylös suorilla käsillä, avaa rintaa ja hartioita."),
                WorkoutExercise(id: "pu-7", name: "Takaolkapääaktivointi", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Nojaa kevyesti eteenpäin, vedä kyynärpäät taaksepäin lapoja aktivoiden."),
                WorkoutExercise(id: "pu-8", name: "Face Pull (pöytää vasten)", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Vedä kyynärpäät korkealla kohti kasvoja/rintaa takaolkapäille."),
                WorkoutExercise(id: "pu-9", name: "Sivulankku", phase: "main", sets: 3, target: "20 s / puoli", holdSeconds: 20, restSeconds: 45, cue: "Pidä vartalo suorana, paino kyynärpäällä."),
                WorkoutExercise(id: "pu-10", name: "Lankku", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Vakauta keskivartalo treenin loppuun.")
            ]
        ),
        WorkoutProgram(
            id: "pull-back-biceps",
            title: "Selkä, Hauis & Takaolkapäät (Pull)",
            category: "pull",
            level: "Perustaso",
            summary: "Lapaluiden aktivointi + vedot, leuanvedot, takaolkapäät ja roikunta.",
            progressionNote: "Lisää toistoja leuanvedoissa tai pidennä Dead Hang -pitoa kohti 45–60 sekuntia.",
            exercises: [
                WorkoutExercise(id: "pl-w1", name: "Wall Slides", phase: "warmup", sets: 3, target: "10", restSeconds: 30, cue: "Selkä seinää vasten, liu'uta käsiä ja kyynärpäitä seinää pitkin ylös."),
                WorkoutExercise(id: "pl-w2", name: "Bird Dog", phase: "warmup", sets: 3, target: "10 / puoli", restSeconds: 30, cue: "Ojenna vastakkainen käsi ja jalka hallitusti, aktivoi keskivartalo."),
                WorkoutExercise(id: "pl-w3", name: "Scapular Push-Ups", phase: "warmup", sets: 3, target: "10", restSeconds: 30, cue: "Aktivoi lapalihakset ja olkapäiden tuki suorilla käsillä."),
                WorkoutExercise(id: "pl-1", name: "Australian Pull-Up (hauispainotus)", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Vedä vaakatasosta rinta tankoa kohti, hallittu lasku."),
                WorkoutExercise(id: "pl-2", name: "Leuanveto (Pull-Ups)", phase: "main", sets: 3, target: "5–8", restSeconds: 120, cue: "Täydet vedot. Tarvittaessa apuväline tai negatiivinen lasku."),
                WorkoutExercise(id: "pl-3", name: "Face Pull (ilman välineitä)", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Vedä rintaa kohti kyynärpäät korkealla."),
                WorkoutExercise(id: "pl-4", name: "T-, Y- ja V-nostot", phase: "main", sets: 3, target: "8 / asento", restSeconds: 60, cue: "Vatsamakuulla nosta kädet vuorotellen T-, Y- ja V-asentoon."),
                WorkoutExercise(id: "pl-5", name: "Superman Hold", phase: "main", sets: 3, target: "20 s", holdSeconds: 20, restSeconds: 45, cue: "Aktivoi alaselkä ja hartiat tasaisella pidolla."),
                WorkoutExercise(id: "pl-6", name: "Side Plank Dips", phase: "main", sets: 3, target: "10 / puoli", restSeconds: 45, cue: "Hallittu lantion lasku ja nosto kyljille."),
                WorkoutExercise(id: "pl-7", name: "Reverse Plank Bridge", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 60, cue: "Pidä lantio ylhäällä, aktivoi selkä ja takaolkapäät."),
                WorkoutExercise(id: "pl-8", name: "Dead Hang", phase: "main", sets: 2, target: "20 s", holdSeconds: 20, restSeconds: 60, cue: "Roiku tangossa hartiat aktiivisina, vahvistaa otetta ja selkää.")
            ]
        ),
        WorkoutProgram(
            id: "leg-core-friday",
            title: "Jalat & Vatsa (Leg/Core)",
            category: "legcore",
            level: "Aloittelija",
            summary: "Alakropan voima, pohkeet ja monipuolinen keskivartalotreeni.",
            progressionNote: "Kun peruskyykyt kevenevät, siirry bulgarialaisiin kyykkyihin tai Pistol Squat -progressioon.",
            exercises: [
                WorkoutExercise(id: "lc-w1", name: "Avustetut kyykyt", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Kevyt lämmittely polville ja lonkille."),
                WorkoutExercise(id: "lc-w2", name: "Polvennostot", phase: "warmup", sets: 2, target: "12 / jalka", restSeconds: 30, cue: "Nosta polvi reippaasti ylös halliten keskivartaloa."),
                WorkoutExercise(id: "lc-w3", name: "Takareiden venytys", phase: "warmup", sets: 2, target: "20 s / jalka", holdSeconds: 20, restSeconds: 20, cue: "Rauhallinen venytys ilman nykimistä."),
                WorkoutExercise(id: "lc-w4", name: "Kissa–lehmä -venytys", phase: "warmup", sets: 3, target: "8", restSeconds: 20, cue: "Pyöristä ja notkista selkä hengityksen tahtiin."),
                WorkoutExercise(id: "lc-1", name: "Kyykyt", phase: "main", sets: 3, target: "12", restSeconds: 75, cue: "Jalat lantion leveydellä, selkä suorana, reidet lattian suuntaisiksi."),
                WorkoutExercise(id: "lc-2", name: "Sivukyykyt", phase: "main", sets: 3, target: "10 / jalka", restSeconds: 60, cue: "Leveä askel sivulle, laskeudu kyykkyyn ja ponnista takaisin."),
                WorkoutExercise(id: "lc-3", name: "Pohjenousut", phase: "main", sets: 3, target: "15", restSeconds: 45, cue: "Nouse päkiöille mahdollisimman ylös ja laske hitaasti."),
                WorkoutExercise(id: "lc-4", name: "Lankku", phase: "main", sets: 3, target: "30 s", holdSeconds: 30, restSeconds: 45, cue: "Kyynärvarret lattiassa, vartalo suorassa linjassa."),
                WorkoutExercise(id: "lc-5", name: "Lankku sivupolvennosto / dipsit", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 45, cue: "Lankusta nosta polvi sivulle kohti vatsaa tai tee hallittu lantion lasku sivuille."),
                WorkoutExercise(id: "lc-6", name: "Pyöräilyvatsat (Bicycle Crunches)", phase: "main", sets: 3, target: "20 (10 / puoli)", restSeconds: 45, cue: "Tuo vastakkainen kyynärpää kohti nousevaa polvea hallitusti."),
                WorkoutExercise(id: "lc-7", name: "Superman Hold (2 s pito)", phase: "main", sets: 3, target: "10", restSeconds: 45, cue: "Nosta kädet ja jalat yhtaikaa, pidä 2 sekuntia ylhäällä."),
                WorkoutExercise(id: "lc-8", name: "Reverse Crunch", phase: "main", sets: 3, target: "12", restSeconds: 45, cue: "Selinmakuulta nosta lantio ja polvet hallitusti kohti rintaa.")
            ]
        ),
        WorkoutProgram(
            id: "upper-rear-delts",
            title: "Yläkroppa & Takaolkapäät (Upper)",
            category: "upper",
            level: "Perustaso",
            summary: "Tasapainoinen työntö + veto -yläkroppatreeni takaolkapääpainotuksella.",
            progressionNote: "Pidä tekniikka terävänä ja lisää sarjataukoa 90–120 sekuntiin raskaissa leuoissa ja dipeissä.",
            exercises: [
                WorkoutExercise(id: "up-w1", name: "Wall Slides", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Avaa yläselkä ja olkapäät ennen kuormitusta."),
                WorkoutExercise(id: "up-w2", name: "Scapular Push-Ups", phase: "warmup", sets: 2, target: "10", restSeconds: 30, cue: "Aktivoi lapatuki."),
                WorkoutExercise(id: "up-1", name: "Yksipuoliset punnerrukset", phase: "main", sets: 3, target: "8 / puoli", restSeconds: 75, cue: "Siirrä painoa enemmän heikommalle kädelle."),
                WorkoutExercise(id: "up-2", name: "Reverse Plank Bridge", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Nosta lantio ylös suorilla käsillä selinmakuulta."),
                WorkoutExercise(id: "up-3", name: "Pike-punnerrus (Peak Push-Up)", phase: "main", sets: 3, target: "8", restSeconds: 90, cue: "V-asento, laske pää hallitusti lattiaa kohti."),
                WorkoutExercise(id: "up-4", name: "Tankoveto (Australian Pull-Up)", phase: "main", sets: 3, target: "8", restSeconds: 75, cue: "Vedä rinta matalaa tankoa kohti."),
                WorkoutExercise(id: "up-5", name: "Leuanveto", phase: "main", sets: 3, target: "5–8", restSeconds: 90, cue: "Hallittu veto ja lasku."),
                WorkoutExercise(id: "up-6", name: "Face Pull (ilman välineitä)", phase: "main", sets: 3, target: "10", restSeconds: 60, cue: "Nojaa pöytään, vedä kyynärpäät korkealla rintaa kohti."),
                WorkoutExercise(id: "up-7", name: "Dipit", phase: "main", sets: 3, target: "8–12", restSeconds: 90, cue: "Kyynärpäät lähellä kylkiä, vahva loppuojennus."),
                WorkoutExercise(id: "up-8", name: "Sivulankku", phase: "main", sets: 3, target: "20 s / puoli", holdSeconds: 20, restSeconds: 45, cue: "Vartalo suorana kyynärpään varassa.")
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
