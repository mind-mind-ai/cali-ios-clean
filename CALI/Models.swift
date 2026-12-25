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

    var workoutType: WorkoutType {
        WorkoutType(rawValue: type) ?? .push
    }

    init(type: String, note: String = "", pr: Bool = false, emoji: String? = nil, skillId: String? = nil, skillResult: String? = nil) {
        self.type = type
        self.note = note
        self.pr = pr
        self.emoji = emoji
        self.skillId = skillId
        self.skillResult = skillResult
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
    }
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
