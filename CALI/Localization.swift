import Foundation
import SwiftUI
import UIKit

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case fi, en, es, zh, hi, ar, pt, fr, de, ja, ru

    var id: String { rawValue }

    var flag: String {
        switch self {
        case .fi: "🇫🇮"
        case .en: "🇬🇧"
        case .es: "🇪🇸"
        case .zh: "🇨🇳"
        case .hi: "🇮🇳"
        case .ar: "🇸🇦"
        case .pt: "🇧🇷"
        case .fr: "🇫🇷"
        case .de: "🇩🇪"
        case .ja: "🇯🇵"
        case .ru: "🇷🇺"
        }
    }

    var shortCode: String { rawValue.uppercased() }

    var nativeName: String {
        switch self {
        case .fi: "Suomi"
        case .en: "English"
        case .es: "Español"
        case .zh: "中文"
        case .hi: "हिन्दी"
        case .ar: "العربية"
        case .pt: "Português"
        case .fr: "Français"
        case .de: "Deutsch"
        case .ja: "日本語"
        case .ru: "Русский"
        }
    }

    var months: [String] {
        switch self {
        case .fi: ["Tammikuu","Helmikuu","Maaliskuu","Huhtikuu","Toukokuu","Kesäkuu","Heinäkuu","Elokuu","Syyskuu","Lokakuu","Marraskuu","Joulukuu"]
        case .en: ["January","February","March","April","May","June","July","August","September","October","November","December"]
        case .es: ["Enero","Febrero","Marzo","Abril","Mayo","Junio","Julio","Agosto","Septiembre","Octubre","Noviembre","Diciembre"]
        case .zh: ["一月","二月","三月","四月","五月","六月","七月","八月","九月","十月","十一月","十二月"]
        case .hi: ["जनवरी","फ़रवरी","मार्च","अप्रैल","मई","जून","जुलाई","अगस्त","सितंबर","अक्टूबर","नवंबर","दिसंबर"]
        case .ar: ["يناير","فبراير","مارس","أبريل","مايو","يونيو","يوليو","أغسطس","سبتمبر","أكتوبر","نوفمبر","ديسمبر"]
        case .pt: ["Janeiro","Fevereiro","Março","Abril","Maio","Junho","Julho","Agosto","Setembro","Outubro","Novembro","Dezembro"]
        case .fr: ["Janvier","Février","Mars","Avril","Mai","Juin","Juillet","Août","Septembre","Octobre","Novembre","Décembre"]
        case .de: ["Januar","Februar","März","April","Mai","Juni","Juli","August","September","Oktober","November","Dezember"]
        case .ja: ["1月","2月","3月","4月","5月","6月","7月","8月","9月","10月","11月","12月"]
        case .ru: ["Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь","Ноябрь","Декабрь"]
        }
    }

    var monthsShort: [String] {
        switch self {
        case .fi: ["Tam","Hel","Maa","Huh","Tou","Kes","Hei","Elo","Syy","Lok","Mar","Jou"]
        case .en: ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
        case .es: ["Ene","Feb","Mar","Abr","May","Jun","Jul","Ago","Sep","Oct","Nov","Dic"]
        case .zh: ["1月","2月","3月","4月","5月","6月","7月","8月","9月","10月","11月","12月"]
        case .hi: ["जन","फ़र","मार्च","अप्रै","मई","जून","जुला","अग","सित","अक्टू","नवं","दिस"]
        case .ar: ["ينا","فبر","مار","أبر","ماي","يون","يول","أغس","سبت","أكت","نوف","ديس"]
        case .pt: ["Jan","Fev","Mar","Abr","Mai","Jun","Jul","Ago","Set","Out","Nov","Dez"]
        case .fr: ["Jan","Fév","Mar","Avr","Mai","Juin","Juil","Aoû","Sep","Oct","Nov","Déc"]
        case .de: ["Jan","Feb","Mär","Apr","Mai","Jun","Jul","Aug","Sep","Okt","Nov","Dez"]
        case .ja: ["1月","2月","3月","4月","5月","6月","7月","8月","9月","10月","11月","12月"]
        case .ru: ["Янв","Фев","Мар","Апр","Май","Июн","Июл","Авг","Сен","Окт","Ноя","Дек"]
        }
    }

    var weekdaysShort: [String] {
        switch self {
        case .fi: ["MA","TI","KE","TO","PE","LA","SU"]
        case .en: ["MO","TU","WE","TH","FR","SA","SU"]
        case .es: ["LU","MA","MI","JU","VI","SA","DO"]
        case .zh: ["一","二","三","四","五","六","日"]
        case .hi: ["सो","मं","बु","गु","शु","श","र"]
        case .ar: ["ن","ث","ر","خ","ج","س","ح"]
        case .pt: ["SE","TE","QA","QI","SX","SA","DO"]
        case .fr: ["LU","MA","ME","JE","VE","SA","DI"]
        case .de: ["MO","DI","MI","DO","FR","SA","SO"]
        case .ja: ["月","火","水","木","金","土","日"]
        case .ru: ["ПН","ВТ","СР","ЧТ","ПТ","СБ","ВС"]
        }
    }
}

@MainActor
final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()

    private let storageKey = "cali_app_language_v1"

    @Published var current: AppLanguage {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: storageKey)
            if let sharedDefaults = UserDefaults(suiteName: CaliConstants.appGroupID) {
                sharedDefaults.set(current.rawValue, forKey: storageKey)
            }
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: storageKey)
        current = saved.flatMap(AppLanguage.init(rawValue:)) ?? .fi
    }

    func monthName(_ month1Based: Int) -> String {
        let idx = max(0, min(11, month1Based - 1))
        return current.months[idx]
    }

    func monthShort(_ month1Based: Int) -> String {
        let idx = max(0, min(11, month1Based - 1))
        return current.monthsShort[idx]
    }

    func workoutLabel(_ type: WorkoutType) -> String {
        switch type {
        case .rest: return t("Lepo")
        case .sick: return t("Kipeä")
        case .miss: return t("Ei tehty")
        default: return type.label
        }
    }

    func workoutCellLabel(_ type: WorkoutType) -> String {
        switch type {
        case .miss: return t("Ei")
        case .rest: return t("Lepo")
        case .sick: return t("Kipeä")
        default: return type.label
        }
    }

    func tabTitle(_ tab: MainTab) -> String {
        t(tab.title)
    }

    func t(_ fi: String) -> String {
        guard current != .fi else { return fi }
        return Self.translations[current]?[fi] ?? Self.translations[.en]?[fi] ?? fi
    }

    // Finnish key -> translations for 10 major global languages
    private static let translations: [AppLanguage: [String: String]] = [
        .en: [
            "Valitse kieli": "Choose Language",
            "Vieritä valitaksesi kielen": "Scroll to select language",
            "Valmis": "Done",
            "Sulje": "Close",
            "Peruuta": "Cancel",
            "Tallenna": "Save",
            "Tallennettu ✓": "Saved ✓",
            "Poista": "Delete",
            "Muokkaa": "Edit",
            "Lisää": "Add",
            "Oletus": "Default",
            "Kaikki": "All",
            "Kalenteri": "Calendar",
            "Taidot": "Skills",
            "Ajastin": "Timer",
            "Kuvat": "Photos",
            "Lihakset": "Muscles",
            "Ohje": "Guide",
            "Tilastot": "Stats",
            "Kehon mitat": "Body Metrics",
            "Asetukset": "Settings",
            "Lihas": "Muscle",
            "Ryhmät": "Groups",
            "Hyppynaru": "Jump Rope",
            "Ohjelmat": "Programs",
            "Lihasryhmät · Hyppynaru · Ulko / Koti": "Muscles · Jump Rope · Outdoor / Home",
            "Edestä": "Front",
            "Takaa": "Back",
            "Liike": "Motion",
            "Kuva": "Visual",
            "Suoritus": "Steps",
            "Päälihas": "Primary",
            "Tukilihakset": "Secondary",
            "AKTIIVISET LIHAKSET": "ACTIVE MUSCLES",
            "TREENIN TOTEUTUS": "WORKOUT MODE",
            "Ohjelman mukaan": "Program",
            "Oma / Vapaa": "Freestyle / Own",
            "Muu treeni": "Other",
            "Muu": "Other",
            "ERIKOISLIIKKEET (VALINNAINEN)": "BONUS MOVES (OPTIONAL)",
            "YLEISET TIEDOT": "GENERAL",
            "YLÄVARTALO": "UPPER BODY",
            "HAUIKSET": "BICEPS",
            "REIDET & POHKEET": "THIGHS & CALVES",
            "Pituus": "Height",
            "Rasva": "Body Fat",
            "Paino": "Weight",
            "Niska": "Neck",
            "Rinta": "Chest",
            "Vyötärö": "Waist",
            "Lonkat": "Hips",
            "Hauis (Vasen)": "Biceps (Left)",
            "Hauis (Oikea)": "Biceps (Right)",
            "Reisi (Vasen)": "Thigh (Left)",
            "Reisi (Oikea)": "Thigh (Right)",
            "Pohje (Vasen)": "Calf (Left)",
            "Pohje (Oikea)": "Calf (Right)",
            "Olkapäät": "Shoulders",
            "Hauis": "Biceps",
            "Kyynärvarret": "Forearms",
            "Vatsalihakset": "Abs",
            "Vino vatsa": "Obliques",
            "Etureidet": "Quads",
            "Lähentäjät": "Adductors",
            "Sääret": "Shins",
            "Epäkkäät": "Traps",
            "Leveä selkä": "Lats",
            "Ojentajat": "Triceps",
            "Alaselkä": "Lower Back",
            "Pakarat": "Glutes",
            "Takareidet": "Hamstrings",
            "Pohkeet": "Calves",
            "Vatsa": "Core",
            "Kädet": "Arms",
            "Selkä": "Back",
            "Jalat": "Legs",
            "Kunto": "Cardio",
            "Venyttely": "Mobility",
            "Ulko": "Outdoor",
            "Koti": "Home",
            "Sali": "Gym",
            "Rutiinit": "Routines",
            "Työ (mm:ss)": "Work (mm:ss)",
            "Lepo (mm:ss)": "Rest (mm:ss)",
            "Kierrokset": "Rounds",
            "Aseta arvot": "Apply",
            "Tyhjennä": "Clear",
            "Mitä erityisharjoitusta teit? (esim. Planche, Human Flag…)": "What special exercise did you do? (e.g. Planche, Human Flag…)",
            "Tulos (esim. 3×6 tai 35 s)": "Result (e.g. 3×6 or 35 s)",
            "Merkitse nykyinen porras suoritetuksi ✓": "Mark current step completed ✓",
            "Synkronoitu": "Synced",
            "Tunnuskoodi": "Passcode",
            "Kirjaudu sisään": "Sign In",
            "Kirjaudutaan…": "Signing in…",
            "Kirjaudu ulos": "Sign Out",
            "Treenimuistutukset & ajastimen hälytykset": "Workout reminders & timer alerts",
            "Salli": "Allow",
            "SEURAAVA TREENI": "NEXT WORKOUT",
            "Kirjaa": "Log",
            "TÄMÄ VIIKKO": "THIS WEEK",
            "KUUKAUSI": "MONTH",
            "tehty": "done",
            "ei": "miss",
            "MATKA 🎂": "JOURNEY 🎂",
            "Tänään": "Today",
            "Tehty": "Done",
            "Ei / kipeä": "Miss / sick",
            "Lepo": "Rest",
            "Kipeä": "Sick",
            "Ei tehty": "Missed",
            "Ei": "No",
            "Aktiivinen tavoite": "Active goal",
            "Taidot →": "Skills →",
            "✓ Tehty": "✓ Done",
            "Kaikki portaat suoritettu 🏆": "All steps completed 🏆",
            "Piilota portaat": "Hide steps",
            "Näytä kaikki portaat": "Show all steps",
            "Muistiinpano & saavutukset": "Notes & milestones",
            "Lisää kuukauden yhteenveto, fiilis tai virstanpylväs…": "Add monthly summary, mood or milestone…",
            "AKTIIVISET FOKUSMUISTILAPUT": "ACTIVE FOCUS NOTES",
            "Ei aktiivisia muistilappuja.": "No active focus notes.",
            "Lisää muistutus (esim. sivuolkapäät, hidas lasku…)": "Add focus reminder…",
            "TREENI TAI TILA": "WORKOUT OR STATUS",
            "MOTIVAATIO-EMOJI & TARRAT": "MOTIVATION EMOJI & STICKERS",
            "Huipputreeni / PR ★": "Peak session / PR ★",
            "TAITOHARJOITUS (VALINNAINEN)": "SKILL PRACTICE (OPTIONAL)",
            "— Ei erillistä taitoa —": "— None —",
            "MUISTIINPANO": "NOTE",
            "Fiilis, ennätykset, puolikkaat…": "Feeling, PRs, partials…",
            "Poista päivän merkintä": "Delete day entry",
            "Valitse kuukausi": "Select Month",
            "Tähän kuuhun": "This Month",
            "Askel askeleelta kohti vaativimpia liikkeitä": "Step by step toward advanced movements",
            "Kiinnitä aktiivinen tavoite etusivulle ja kuittaa portaat sitä mukaa kun tekniikka ja toistot täyttyvät.": "Pin an active goal to the calendar and check off steps as your strength progresses.",
            "+ Oma": "+ Custom",
            "Aktiivinen": "Active",
            "Aseta aktiiviseksi": "Set active",
            "Nollaa": "Reset",
            "Aloita": "Start",
            "Tauko": "Pause",
            "Jatka": "Resume",
            "Sarjatauko": "Rest Timer",
            "Pito / Kello": "Hold / Clock",
            "Sekuntikello": "Stopwatch",
            "Intervalli": "Interval",
            "Ohjattu treeni": "Guided",
            "Eri kellonaika eri päiville": "Different time per day",
            "Toimii ja soi taustalla myös apin ulkopuolella": "Runs and chimes in the background too",
            "OMA AJAN VALINTA": "CUSTOM TIME",
            "Aseta": "Set",
            "+ Pikavalinta": "+ Preset",
            "INTERVALLIAJASTIN (TYÖ / LEPO / KIERROKSET)": "INTERVAL TIMER (WORK / REST / ROUNDS)",
            "Työ (s)": "Work (s)",
            "Lepo (s)": "Rest (s)",
            "ÄÄNI, VOIMAKKUUS & NÄYTTÖ": "SOUND, VOLUME & DISPLAY",
            "Testaa": "Test",
            "3–2–1 loppuhetken laskentaäänet": "3–2–1 countdown ticks",
            "Pidä näyttö päällä ajastimen käydessä": "Keep screen awake while running",
            "Pois": "Off",
            "Kuvat & Galleria": "Photos & Gallery",
            "Ravinto & Ohje": "Nutrition & Plan",
            "LISÄÄ KEHITYS- TAI TREENIKUVA": "ADD PROGRESS PHOTO",
            "Ota kuva": "Take Photo",
            "Kuvakirjasto": "Photo Library",
            "ENNEN / NYT -VERTAILU": "BEFORE / AFTER COMPARE",
            "PÄIVÄN RAVINTO-OHJE": "DAILY NUTRITION",
            "VIIKKO-OHJELMA & INTENSITEETTI (MA–SU)": "WEEKLY SPLIT & INTENSITY",
            "HARJOITTELUN 3 PILARIA & PERIAATTEET": "3 TRAINING PILLARS",
            "SUORITUSKYKY & ANALYTIIKKA": "PERFORMANCE & ANALYTICS",
            "Calisthenics-kokonaiskatsaus": "Calisthenics Overview",
            "KUUKAUSITRENDI (TEHDYT TREENIT / KK)": "MONTHLY TREND (WORKOUTS / MO)",
            "AKTIIVISUUSKARTTA · VIIMEISET 20 VIIKKOA": "ACTIVITY HEATMAP · LAST 20 WEEKS",
            "TREENIJAKAUMA & TASAPAINO": "WORKOUT SPLIT & BALANCE",
            "PAINOKEHITYS & LÄHTÖTILANNE (KG)": "WEIGHT PROGRESS (KG)",
            "ASETUKSET & TREENIKIERTO": "SETTINGS & ROTATION",
            "Motivaatioteksti": "Motivation text",
            "Tallenna asetukset": "Save Settings",
            "SYNKRONOINTI, VARMUUSKOPIO & ISTUNTO": "SYNC, BACKUP & SESSION",
            "Synkronoi": "Sync",
            "Varmuuskopio (JSON)": "Backup (JSON)",
            "Tuo JSON": "Import JSON",
            "Ilmoitukset": "Notifications",
            "ILMOITUKSET & MUISTUTUKSET": "NOTIFICATIONS & REMINDERS",
            "Treenimuistutus": "Workout Reminder",
            "Kellonaika": "Time",
            "Ohita jos tänään jo kirjattu": "Skip if already logged today",
            "Vaihtuvat motivaatioviestit": "Rotating motivation quotes",
            "Oma motivaatioteksti (tyhjä = vaihtuva)": "Custom motivation text (empty = rotating)",
            "Esikatselu": "Preview",
            "Ilmoitusääni": "Notification Sound",
            "Käytössä kaikissa muistutuksissa ja torkuissa.": "Used for all reminders and snoozes.",
            "Kuuntele": "Preview",
            "Torkku (Snooze)": "Snooze",
            "Automaattinen uusintamuistutus": "Automatic follow-up reminder",
            "Sunnuntain viikkotavoitetarkistus": "Sunday weekly goal check-in",
            "Ravintomuistutukset (Aamu / Lämmin / Ilta)": "Meal reminders (Morning / Lunch / Evening)",
            "Lähetä testi-ilmoitus (3 s)": "Send test notification (3 s)",
            "Ilmoitukset sallittu ✓": "Notifications allowed ✓",
            "Salli ilmoitukset": "Allow notifications",
            "Estetty iOS-asetuksissa": "Blocked in iOS Settings"
        ],
        .es: [
            "Valitse kieli": "Elegir idioma",
            "Vieritä valitaksesi kielen": "Desplaza para elegir idioma",
            "Valmis": "Listo",
            "Sulje": "Cerrar",
            "Peruuta": "Cancelar",
            "Tallenna": "Guardar",
            "Tallennettu ✓": "Guardado ✓",
            "Poista": "Eliminar",
            "Muokkaa": "Editar",
            "Lisää": "Añadir",
            "Oletus": "Predeterminado",
            "Kaikki": "Todos",
            "Kalenteri": "Calendario",
            "Taidot": "Habilidades",
            "Ajastin": "Temporizador",
            "Kuvat": "Fotos",
            "Tilastot": "Estadísticas",
            "Synkronoitu": "Sincronizado",
            "Tunnuskoodi": "Código",
            "Kirjaudu sisään": "Iniciar sesión",
            "Kirjaudutaan…": "Iniciando…",
            "Kirjaudu ulos": "Cerrar sesión",
            "Treenimuistutukset & ajastimen hälytykset": "Recordatorios y alertas",
            "Salli": "Permitir",
            "SEURAAVA TREENI": "PRÓXIMO ENTRENO",
            "Kirjaa": "Registrar",
            "TÄMÄ VIIKKO": "ESTA SEMANA",
            "KUUKAUSI": "MES",
            "tehty": "hechos",
            "ei": "no",
            "MATKA 🎂": "CAMINO 🎂",
            "Tänään": "Hoy",
            "Tehty": "Hecho",
            "Ei / kipeä": "No / enfermo",
            "Lepo": "Descanso",
            "Kipeä": "Enfermo",
            "Ei tehty": "Fallado",
            "Ei": "No",
            "Aktiivinen tavoite": "Meta activa",
            "Taidot →": "Habilidades →",
            "✓ Tehty": "✓ Hecho",
            "Kaikki portaat suoritettu 🏆": "Todos los pasos completados 🏆",
            "Piilota portaat": "Ocultar pasos",
            "Näytä kaikki portaat": "Ver todos los pasos",
            "Muistiinpano & saavutukset": "Notas y logros",
            "AKTIIVISET FOKUSMUISTILAPUT": "NOTAS DE ENFOQUE",
            "TREENI TAI TILA": "ENTRENO O ESTADO",
            "MOTIVAATIO-EMOJI & TARRAT": "EMOJIS Y STICKERS",
            "Huipputreeni / PR ★": "Entreno top / PR ★",
            "TAITOHARJOITUS (VALINNAINEN)": "HABILIDAD (OPCIONAL)",
            "— Ei erillistä taitoa —": "— Ninguna —",
            "MUISTIINPANO": "NOTA",
            "Poista päivän merkintä": "Eliminar registro",
            "Valitse kuukausi": "Elegir mes",
            "Tähän kuuhun": "Este mes",
            "+ Oma": "+ Propia",
            "Aktiivinen": "Activa",
            "Aseta aktiiviseksi": "Activar",
            "Nollaa": "Reiniciar",
            "Aloita": "Iniciar",
            "Tauko": "Pausa",
            "Jatka": "Reanudar",
            "Sarjatauko": "Descanso",
            "Pito / Kello": "Cronómetro",
            "Sekuntikello": "Cronómetro",
            "Intervalli": "Intervalos",
            "Ohjattu treeni": "Guiado",
            "Eri kellonaika eri päiville": "Hora distinta por día",
            "Toimii ja soi taustalla myös apin ulkopuolella": "Funciona y suena en segundo plano",
            "Aseta": "Fijar",
            "Testaa": "Probar",
            "Pois": "No",
            "Ota kuva": "Tomar foto",
            "Kuvakirjasto": "Galería",
            "Ilmoitukset": "Notificaciones",
            "ILMOITUKSET & MUISTUTUKSET": "NOTIFICACIONES",
            "Treenimuistutus": "Recordatorio de entreno",
            "Kellonaika": "Hora",
            "Ohita jos tänään jo kirjattu": "Omitir si ya se registró hoy",
            "Vaihtuvat motivaatioviestit": "Frases motivadoras rotativas",
            "Ilmoitusääni": "Sonido de notificación",
            "Kuuntele": "Escuchar",
            "Torkku (Snooze)": "Posponer",
            "Automaattinen uusintamuistutus": "Recordatorio automático extra",
            "Sunnuntain viikkotavoitetarkistus": "Revisión dominical de meta",
            "Ravintomuistutukset (Aamu / Lämmin / Ilta)": "Recordatorios de comidas",
            "Lähetä testi-ilmoitus (3 s)": "Enviar notificación de prueba (3 s)",
            "Ilmoitukset sallittu ✓": "Permitidas ✓"
        ],
        .zh: [
            "Valitse kieli": "选择语言",
            "Vieritä valitaksesi kielen": "滚动选择语言",
            "Valmis": "完成",
            "Sulje": "关闭",
            "Peruuta": "取消",
            "Tallenna": "保存",
            "Tallennettu ✓": "已保存 ✓",
            "Poista": "删除",
            "Muokkaa": "编辑",
            "Lisää": "添加",
            "Oletus": "默认",
            "Kaikki": "全部",
            "Kalenteri": "日历",
            "Taidot": "技能",
            "Ajastin": "计时器",
            "Kuvat": "照片",
            "Tilastot": "统计",
            "Synkronoitu": "已同步",
            "Tunnuskoodi": "密码",
            "Kirjaudu sisään": "登录",
            "Kirjaudutaan…": "登录中…",
            "Kirjaudu ulos": "退出登录",
            "Treenimuistutukset & ajastimen hälytykset": "训练提醒与计时器提示",
            "Salli": "允许",
            "SEURAAVA TREENI": "下次训练",
            "Kirjaa": "记录",
            "TÄMÄ VIIKKO": "本周",
            "KUUKAUSI": "本月",
            "tehty": "完成",
            "ei": "未练",
            "MATKA 🎂": "历程 🎂",
            "Tänään": "今天",
            "Tehty": "完成",
            "Ei / kipeä": "未练/生病",
            "Lepo": "休息",
            "Kipeä": "生病",
            "Ei tehty": "未完成",
            "Ei": "无",
            "Aktiivinen tavoite": "当前目标",
            "Taidot →": "技能 →",
            "✓ Tehty": "✓ 完成",
            "Kaikki portaat suoritettu 🏆": "所有阶段已完成 🏆",
            "Piilota portaat": "隐藏阶段",
            "Näytä kaikki portaat": "显示全部阶段",
            "Muistiinpano & saavutukset": "月度笔记与里程碑",
            "AKTIIVISET FOKUSMUISTILAPUT": "重点提示",
            "TREENI TAI TILA": "训练或状态",
            "MOTIVAATIO-EMOJI & TARRAT": "激励表情与贴纸",
            "Huipputreeni / PR ★": "巅峰训练 / PR ★",
            "TAITOHARJOITUS (VALINNAINEN)": "技能训练（可选）",
            "— Ei erillistä taitoa —": "— 无 —",
            "MUISTIINPANO": "备注",
            "Poista päivän merkintä": "删除当天记录",
            "Valitse kuukausi": "选择月份",
            "Tähän kuuhun": "本月",
            "+ Oma": "+ 自定义",
            "Aktiivinen": "进行中",
            "Aseta aktiiviseksi": "设为当前",
            "Nollaa": "重置",
            "Aloita": "开始",
            "Tauko": "暂停",
            "Jatka": "继续",
            "Sarjatauko": "组间休息",
            "Pito / Kello": "计时 / 支撑",
            "Sekuntikello": "秒表",
            "Intervalli": "间歇",
            "Ohjattu treeni": "跟练课程",
            "Eri kellonaika eri päiville": "每日独立时间",
            "Toimii ja soi taustalla myös apin ulkopuolella": "后台同样持续计时并响铃",
            "Aseta": "设定",
            "Testaa": "试听",
            "Pois": "关闭",
            "Ota kuva": "拍照",
            "Kuvakirjasto": "相册",
            "Ilmoitukset": "通知",
            "ILMOITUKSET & MUISTUTUKSET": "通知与提醒",
            "Treenimuistutus": "训练提醒",
            "Kellonaika": "时间",
            "Ohita jos tänään jo kirjattu": "今日已记录则跳过",
            "Vaihtuvat motivaatioviestit": "轮换激励语",
            "Ilmoitusääni": "提示音",
            "Kuuntele": "试听",
            "Torkku (Snooze)": "稍后提醒",
            "Automaattinen uusintamuistutus": "自动二次提醒",
            "Sunnuntain viikkotavoitetarkistus": "周日周目标检查",
            "Ravintomuistutukset (Aamu / Lämmin / Ilta)": "饮食提醒（早/午/晚）",
            "Lähetä testi-ilmoitus (3 s)": "发送测试通知 (3秒)",
            "Ilmoitukset sallittu ✓": "已允许通知 ✓"
        ],
        .hi: [
            "Valitse kieli": "भाषा चुनें",
            "Vieritä valitaksesi kielen": "भाषा चुनने के लिए स्क्रॉल करें",
            "Valmis": "पूर्ण",
            "Sulje": "बंद करें",
            "Peruuta": "रद्द करें",
            "Tallenna": "सहेजें",
            "Tallennettu ✓": "सहेजा गया ✓",
            "Poista": "हटाएं",
            "Muokkaa": "संपादित करें",
            "Lisää": "जोड़ें",
            "Oletus": "डिफ़ॉल्ट",
            "Kaikki": "सभी",
            "Kalenteri": "कैलेंडर",
            "Taidot": "कौशल",
            "Ajastin": "टाइमर",
            "Kuvat": "फ़ोटो",
            "Tilastot": "आँकड़े",
            "Synkronoitu": "सिंक",
            "Tunnuskoodi": "पासकोड",
            "Kirjaudu sisään": "लॉग इन",
            "Kirjaudu ulos": "लॉग आउट",
            "Salli": "अनुमति दें",
            "SEURAAVA TREENI": "अगला वर्कआउट",
            "Kirjaa": "दर्ज करें",
            "TÄMÄ VIIKKO": "यह सप्ताह",
            "KUUKAUSI": "महीना",
            "tehty": "पूर्ण",
            "ei": "छूटा",
            "MATKA 🎂": "सफ़र 🎂",
            "Tänään": "आज",
            "Tehty": "पूर्ण",
            "Ei / kipeä": "नहीं / बीमार",
            "Lepo": "आराम",
            "Kipeä": "बीमार",
            "Ei tehty": "नहीं किया",
            "Ei": "नहीं",
            "Aktiivinen tavoite": "सक्रिय लक्ष्य",
            "Taidot →": "कौशल →",
            "✓ Tehty": "✓ पूर्ण",
            "Piilota portaat": "चरण छुपाएं",
            "Näytä kaikki portaat": "सभी चरण दिखाएं",
            "TREENI TAI TILA": "वर्कआउट या स्थिति",
            "MOTIVAATIO-EMOJI & TARRAT": "प्रेरणा इमोजी व स्टिकर",
            "Huipputreeni / PR ★": "सर्वश्रेष्ठ / PR ★",
            "MUISTIINPANO": "नोट",
            "Nollaa": "रीसेट",
            "Aloita": "शुरू",
            "Tauko": "रोकें",
            "Jatka": "जारी",
            "Pois": "बंद",
            "Ilmoitukset": "सूचनाएं",
            "Treenimuistutus": "वर्कआउट रिमाइंडर",
            "Kellonaika": "समय",
            "Ilmoitusääni": "सूचना ध्वनि",
            "Kuuntele": "सुनें",
            "Torkku (Snooze)": "स्नूज़",
            "Lähetä testi-ilmoitus (3 s)": "टेस्ट सूचना भेजें (3 सेकंड)"
        ],
        .ar: [
            "Valitse kieli": "اختر اللغة",
            "Vieritä valitaksesi kielen": "مرر لاختيار اللغة",
            "Valmis": "تم",
            "Sulje": "إغلاق",
            "Peruuta": "إلغاء",
            "Tallenna": "حفظ",
            "Tallennettu ✓": "تم الحفظ ✓",
            "Poista": "حذف",
            "Muokkaa": "تعديل",
            "Lisää": "إضافة",
            "Oletus": "افتراضي",
            "Kaikki": "الكل",
            "Kalenteri": "التقويم",
            "Taidot": "المهارات",
            "Ajastin": "المؤقت",
            "Kuvat": "الصور",
            "Tilastot": "الإحصاءات",
            "Synkronoitu": "متزامن",
            "Tunnuskoodi": "رمز المرور",
            "Kirjaudu sisään": "تسجيل الدخول",
            "Kirjaudu ulos": "تسجيل الخروج",
            "Salli": "سماح",
            "SEURAAVA TREENI": "التمرين القادم",
            "Kirjaa": "تسجيل",
            "TÄMÄ VIIKKO": "هذا الأسبوع",
            "KUUKAUSI": "الشهر",
            "tehty": "مكتمل",
            "ei": "فائت",
            "MATKA 🎂": "الرحلة 🎂",
            "Tänään": "اليوم",
            "Tehty": "مكتمل",
            "Ei / kipeä": "لا / مريض",
            "Lepo": "راحة",
            "Kipeä": "مريض",
            "Ei tehty": "لم يتم",
            "Ei": "لا",
            "Aktiivinen tavoite": "الهدف النشط",
            "Taidot →": "المهارات →",
            "✓ Tehty": "✓ تم",
            "Piilota portaat": "إخفاء الخطوات",
            "Näytä kaikki portaat": "عرض كل الخطوات",
            "TREENI TAI TILA": "التمرين أو الحالة",
            "MOTIVAATIO-EMOJI & TARRAT": "الرموز والملصقات",
            "Huipputreeni / PR ★": "أفضل أداء / PR ★",
            "MUISTIINPANO": "ملاحظة",
            "Nollaa": "إعادة",
            "Aloita": "بدء",
            "Tauko": "إيقاف",
            "Jatka": "متابعة",
            "Pois": "إيقاف",
            "Ilmoitukset": "الإشعارات",
            "Treenimuistutus": "تذكير التمرين",
            "Kellonaika": "الوقت",
            "Ilmoitusääni": "صوت الإشعار",
            "Kuuntele": "استماع",
            "Torkku (Snooze)": "غفوة",
            "Lähetä testi-ilmoitus (3 s)": "إرسال إشعار تجريبي (3 ث)"
        ],
        .pt: [
            "Valitse kieli": "Escolher idioma",
            "Vieritä valitaksesi kielen": "Role para escolher o idioma",
            "Valmis": "Pronto",
            "Sulje": "Fechar",
            "Peruuta": "Cancelar",
            "Tallenna": "Salvar",
            "Tallennettu ✓": "Salvo ✓",
            "Poista": "Excluir",
            "Muokkaa": "Editar",
            "Lisää": "Adicionar",
            "Oletus": "Padrão",
            "Kaikki": "Todos",
            "Kalenteri": "Calendário",
            "Taidot": "Habilidades",
            "Ajastin": "Timer",
            "Kuvat": "Fotos",
            "Tilastot": "Estatísticas",
            "Synkronoitu": "Sincronizado",
            "Tunnuskoodi": "Código",
            "Kirjaudu sisään": "Entrar",
            "Kirjaudu ulos": "Sair",
            "Salli": "Permitir",
            "SEURAAVA TREENI": "PRÓXIMO TREINO",
            "Kirjaa": "Registrar",
            "TÄMÄ VIIKKO": "ESTA SEMANA",
            "KUUKAUSI": "MÊS",
            "tehty": "feitos",
            "ei": "não",
            "MATKA 🎂": "JORNADA 🎂",
            "Tänään": "Hoje",
            "Tehty": "Feito",
            "Ei / kipeä": "Não / doente",
            "Lepo": "Descanso",
            "Kipeä": "Doente",
            "Ei tehty": "Faltou",
            "Ei": "Não",
            "Aktiivinen tavoite": "Meta ativa",
            "Taidot →": "Habilidades →",
            "✓ Tehty": "✓ Feito",
            "Piilota portaat": "Ocultar passos",
            "Näytä kaikki portaat": "Ver todos os passos",
            "TREENI TAI TILA": "TREINO OU STATUS",
            "MOTIVAATIO-EMOJI & TARRAT": "EMOJIS E FIGURINHAS",
            "Huipputreeni / PR ★": "Treino top / PR ★",
            "MUISTIINPANO": "NOTA",
            "Nollaa": "Zerar",
            "Aloita": "Iniciar",
            "Tauko": "Pausar",
            "Jatka": "Retomar",
            "Pois": "Off",
            "Ilmoitukset": "Notificações",
            "Treenimuistutus": "Lembrete de treino",
            "Kellonaika": "Horário",
            "Ilmoitusääni": "Som da notificação",
            "Kuuntele": "Ouvir",
            "Torkku (Snooze)": "Soneca",
            "Lähetä testi-ilmoitus (3 s)": "Enviar teste (3 s)"
        ],
        .fr: [
            "Valitse kieli": "Choisir la langue",
            "Vieritä valitaksesi kielen": "Faites défiler pour choisir",
            "Valmis": "Terminé",
            "Sulje": "Fermer",
            "Peruuta": "Annuler",
            "Tallenna": "Enregistrer",
            "Tallennettu ✓": "Enregistré ✓",
            "Poista": "Supprimer",
            "Muokkaa": "Modifier",
            "Lisää": "Ajouter",
            "Oletus": "Par défaut",
            "Kaikki": "Tous",
            "Kalenteri": "Calendrier",
            "Taidot": "Compétences",
            "Ajastin": "Minuteur",
            "Kuvat": "Photos",
            "Tilastot": "Statistiques",
            "Synkronoitu": "Synchronisé",
            "Tunnuskoodi": "Code",
            "Kirjaudu sisään": "Connexion",
            "Kirjaudu ulos": "Déconnexion",
            "Salli": "Autoriser",
            "SEURAAVA TREENI": "PROCHAINE SÉANCE",
            "Kirjaa": "Noter",
            "TÄMÄ VIIKKO": "CETTE SEMAINE",
            "KUUKAUSI": "MOIS",
            "tehty": "faits",
            "ei": "non",
            "MATKA 🎂": "PARCOURS 🎂",
            "Tänään": "Aujourd'hui",
            "Tehty": "Fait",
            "Ei / kipeä": "Raté / malade",
            "Lepo": "Repos",
            "Kipeä": "Malade",
            "Ei tehty": "Manqué",
            "Ei": "Non",
            "Aktiivinen tavoite": "Objectif actif",
            "Taidot →": "Compétences →",
            "✓ Tehty": "✓ Fait",
            "Piilota portaat": "Masquer étapes",
            "Näytä kaikki portaat": "Voir toutes les étapes",
            "TREENI TAI TILA": "SÉANCE OU STATUT",
            "MOTIVAATIO-EMOJI & TARRAT": "ÉMOJIS & STICKERS",
            "Huipputreeni / PR ★": "Séance top / PR ★",
            "MUISTIINPANO": "NOTE",
            "Nollaa": "Réinitialiser",
            "Aloita": "Démarrer",
            "Tauko": "Pause",
            "Jatka": "Reprendre",
            "Pois": "Désactivé",
            "Ilmoitukset": "Notifications",
            "Treenimuistutus": "Rappel d'entraînement",
            "Kellonaika": "Heure",
            "Ilmoitusääni": "Son de notification",
            "Kuuntele": "Écouter",
            "Torkku (Snooze)": "Répéter",
            "Lähetä testi-ilmoitus (3 s)": "Envoyer un test (3 s)"
        ],
        .de: [
            "Valitse kieli": "Sprache wählen",
            "Vieritä valitaksesi kielen": "Zum Auswählen scrollen",
            "Valmis": "Fertig",
            "Sulje": "Schließen",
            "Peruuta": "Abbrechen",
            "Tallenna": "Speichern",
            "Tallennettu ✓": "Gespeichert ✓",
            "Poista": "Löschen",
            "Muokkaa": "Bearbeiten",
            "Lisää": "Hinzufügen",
            "Oletus": "Standard",
            "Kaikki": "Alle",
            "Kalenteri": "Kalender",
            "Taidot": "Skills",
            "Ajastin": "Timer",
            "Kuvat": "Fotos",
            "Tilastot": "Statistik",
            "Synkronoitu": "Synchronisiert",
            "Tunnuskoodi": "Code",
            "Kirjaudu sisään": "Anmelden",
            "Kirjaudu ulos": "Abmelden",
            "Salli": "Erlauben",
            "SEURAAVA TREENI": "NÄCHSTES TRAINING",
            "Kirjaa": "Eintragen",
            "TÄMÄ VIIKKO": "DIESE WOCHE",
            "KUUKAUSI": "MONAT",
            "tehty": "erledigt",
            "ei": "nein",
            "MATKA 🎂": "REISE 🎂",
            "Tänään": "Heute",
            "Tehty": "Erledigt",
            "Ei / kipeä": "Verpasst / krank",
            "Lepo": "Ruhe",
            "Kipeä": "Krank",
            "Ei tehty": "Verpasst",
            "Ei": "Nein",
            "Aktiivinen tavoite": "Aktives Ziel",
            "Taidot →": "Skills →",
            "✓ Tehty": "✓ Fertig",
            "Piilota portaat": "Schritte ausblenden",
            "Näytä kaikki portaat": "Alle Schritte zeigen",
            "TREENI TAI TILA": "TRAINING ODER STATUS",
            "MOTIVAATIO-EMOJI & TARRAT": "MOTIVATIONS-EMOJIS & STICKER",
            "Huipputreeni / PR ★": "Top-Training / PR ★",
            "MUISTIINPANO": "NOTIZ",
            "Nollaa": "Zurücksetzen",
            "Aloita": "Start",
            "Tauko": "Pause",
            "Jatka": "Weiter",
            "Pois": "Aus",
            "Ilmoitukset": "Mitteilungen",
            "Treenimuistutus": "Trainingserinnerung",
            "Kellonaika": "Uhrzeit",
            "Ilmoitusääni": "Benachrichtigungston",
            "Kuuntele": "Anhören",
            "Torkku (Snooze)": "Schlummern",
            "Lähetä testi-ilmoitus (3 s)": "Test senden (3 s)"
        ],
        .ja: [
            "Valitse kieli": "言語を選択",
            "Vieritä valitaksesi kielen": "スクロールして言語を選択",
            "Valmis": "完了",
            "Sulje": "閉じる",
            "Peruuta": "キャンセル",
            "Tallenna": "保存",
            "Tallennettu ✓": "保存済み ✓",
            "Poista": "削除",
            "Muokkaa": "編集",
            "Lisää": "追加",
            "Oletus": "デフォルト",
            "Kaikki": "すべて",
            "Kalenteri": "カレンダー",
            "Taidot": "スキル",
            "Ajastin": "タイマー",
            "Kuvat": "写真",
            "Tilastot": "統計",
            "Synkronoitu": "同期済み",
            "Tunnuskoodi": "パスコード",
            "Kirjaudu sisään": "ログイン",
            "Kirjaudu ulos": "ログアウト",
            "Salli": "許可",
            "SEURAAVA TREENI": "次のトレーニング",
            "Kirjaa": "記録",
            "TÄMÄ VIIKKO": "今週",
            "KUUKAUSI": "今月",
            "tehty": "完了",
            "ei": "未実施",
            "MATKA 🎂": "歩み 🎂",
            "Tänään": "今日",
            "Tehty": "完了",
            "Ei / kipeä": "休み/体調不良",
            "Lepo": "休養",
            "Kipeä": "体調不良",
            "Ei tehty": "未実施",
            "Ei": "なし",
            "Aktiivinen tavoite": "現在の目標",
            "Taidot →": "スキル →",
            "✓ Tehty": "✓ 完了",
            "Piilota portaat": "ステップを隠す",
            "Näytä kaikki portaat": "全ステップを表示",
            "TREENI TAI TILA": "トレーニング / 状態",
            "MOTIVAATIO-EMOJI & TARRAT": "絵文字・ステッカー",
            "Huipputreeni / PR ★": "ベスト記録 / PR ★",
            "MUISTIINPANO": "メモ",
            "Nollaa": "リセット",
            "Aloita": "開始",
            "Tauko": "一時停止",
            "Jatka": "再開",
            "Pois": "オフ",
            "Ilmoitukset": "通知",
            "Treenimuistutus": "トレーニング通知",
            "Kellonaika": "時刻",
            "Ilmoitusääni": "通知音",
            "Kuuntele": "試聴",
            "Torkku (Snooze)": "スヌーズ",
            "Lähetä testi-ilmoitus (3 s)": "テスト通知を送る (3秒)"
        ],
        .ru: [
            "Valitse kieli": "Выберите язык",
            "Vieritä valitaksesi kielen": "Прокрутите для выбора языка",
            "Valmis": "Готово",
            "Sulje": "Закрыть",
            "Peruuta": "Отмена",
            "Tallenna": "Сохранить",
            "Tallennettu ✓": "Сохранено ✓",
            "Poista": "Удалить",
            "Muokkaa": "Изменить",
            "Lisää": "Добавить",
            "Oletus": "По умолч.",
            "Kaikki": "Все",
            "Kalenteri": "Календарь",
            "Taidot": "Навыки",
            "Ajastin": "Таймер",
            "Kuvat": "Фото",
            "Tilastot": "Статистика",
            "Synkronoitu": "Синхр.",
            "Tunnuskoodi": "Код доступа",
            "Kirjaudu sisään": "Войти",
            "Kirjaudu ulos": "Выйти",
            "Salli": "Разрешить",
            "SEURAAVA TREENI": "СЛЕД. ТРЕНИРОВКА",
            "Kirjaa": "Записать",
            "TÄMÄ VIIKKO": "ЭТА НЕДЕЛЯ",
            "KUUKAUSI": "МЕСЯЦ",
            "tehty": "вып.",
            "ei": "проп.",
            "MATKA 🎂": "ПУТЬ 🎂",
            "Tänään": "Сегодня",
            "Tehty": "Выполнено",
            "Ei / kipeä": "Пропуск / болезнь",
            "Lepo": "Отдых",
            "Kipeä": "Болею",
            "Ei tehty": "Пропуск",
            "Ei": "Нет",
            "Aktiivinen tavoite": "Активная цель",
            "Taidot →": "Навыки →",
            "✓ Tehty": "✓ Готово",
            "Piilota portaat": "Скрыть шаги",
            "Näytä kaikki portaat": "Показать все шаги",
            "TREENI TAI TILA": "ТРЕНИРОВКА ИЛИ СТАТУС",
            "MOTIVAATIO-EMOJI & TARRAT": "ЭМОДЗИ И СТИКЕРЫ",
            "Huipputreeni / PR ★": "Топ-тренировка / PR ★",
            "MUISTIINPANO": "ЗАМЕТКА",
            "Nollaa": "Сброс",
            "Aloita": "Старт",
            "Tauko": "Пауза",
            "Jatka": "Продолжить",
            "Pois": "Выкл",
            "Ilmoitukset": "Уведомления",
            "Treenimuistutus": "Напоминание о тренировке",
            "Kellonaika": "Время",
            "Ilmoitusääni": "Звук уведомления",
            "Kuuntele": "Прослушать",
            "Torkku (Snooze)": "Отложить",
            "Lähetä testi-ilmoitus (3 s)": "Тестовое уведомление (3 с)"
        ]
    ]
}

struct LanguagePickerSheet: View {
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Text(lang.current.flag)
                        .font(.system(size: 32))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lang.current.nativeName)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text("\(lang.current.shortCode) · \(lang.t("Vieritä valitaksesi kielen"))")
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Picker(lang.t("Valitse kieli"), selection: $lang.current) {
                    ForEach(AppLanguage.allCases) { item in
                        Text("\(item.flag)  \(item.nativeName)  (\(item.shortCode))")
                            .font(.body.weight(.medium))
                            .tag(item)
                    }
                }
                .pickerStyle(.wheel)
                .frame(maxHeight: 190)
                .onChange(of: lang.current) { _, _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                }

                Spacer(minLength: 0)
            }
            .padding(.bottom, 12)
            .background(CaliTheme.bg)
            .navigationTitle(lang.t("Valitse kieli"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("Valmis")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
