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
        case .ar: ["إث","ثل","أر","خم","جم","سب","أح"]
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
    nonisolated(unsafe) static var activeLanguage: AppLanguage = .fi

    private let storageKey = "cali_app_language_v1"

    @Published var current: AppLanguage {
        didSet {
            Self.activeLanguage = current
            UserDefaults.standard.set(current.rawValue, forKey: storageKey)
            if let sharedDefaults = UserDefaults(suiteName: CaliConstants.appGroupID) {
                sharedDefaults.set(current.rawValue, forKey: storageKey)
            }
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: storageKey)
        let resolved = saved.flatMap(AppLanguage.init(rawValue:)) ?? .fi
        current = resolved
        Self.activeLanguage = resolved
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

    func categoryLabel(_ cat: String) -> String {
        if cat == "all" { return t("Kaikki") }
        if let wt = WorkoutType(rawValue: cat) {
            return workoutLabel(wt)
        }
        return t(cat)
    }

    func weekdayCode(_ fiCode: String) -> String {
        let fiCodes = ["MA", "TI", "KE", "TO", "PE", "LA", "SU"]
        if let idx = fiCodes.firstIndex(of: fiCode.uppercased()) {
            return current.weekdaysShort[idx]
        }
        return fiCode
    }

    func formatDate(_ isoStr: String) -> String {
        guard let d = CaliDate.parse(isoStr) else { return isoStr }
        let comps = CaliDate.cal.dateComponents([.weekday, .day, .month, .year], from: d)
        // Calendar weekday: 1=Sun, 2=Mon..7=Sat -> Monday-first index 0..6
        let monIdx = ((comps.weekday ?? 2) + 5) % 7
        let wd = current.weekdaysShort[monIdx]
        return "\(wd) \(comps.day ?? 1).\(comps.month ?? 1).\(comps.year ?? 2026)"
    }

    nonisolated static func translate(_ fi: String, for language: AppLanguage = LanguageManager.activeLanguage) -> String {
        guard language != .fi else { return fi }
        return Self.tables[language.rawValue]?[fi]
            ?? Self.tables["en"]?[fi]
            ?? fi
    }

    func t(_ fi: String) -> String {
        Self.translate(fi, for: current)
    }

    private nonisolated static let tables: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "i18n", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [String: String]].self, from: data) else {
            return [:]
        }
        return decoded
    }()
}

func L(_ fi: String) -> String {
    LanguageManager.translate(fi)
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
