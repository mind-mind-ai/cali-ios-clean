import SwiftUI

enum CaliTheme {
    // Pure OLED black canvas & subtle eye-friendly dim surfaces
    static let bg = Color.black
    static let card = Color(red: 0.035, green: 0.037, blue: 0.047)
    static let card2 = Color(red: 0.058, green: 0.060, blue: 0.078)
    static let glassFill = Color(red: 0.045, green: 0.048, blue: 0.062).opacity(0.78)
    static let glassHighlight = Color.white.opacity(0.16)
    static let glassShadow = Color.white.opacity(0.04)

    static let border = Color(red: 0.12, green: 0.13, blue: 0.16)
    static let borderStrong = Color(red: 0.20, green: 0.21, blue: 0.27)
    static let fg = Color(red: 0.56, green: 0.59, blue: 0.63)
    static let fgStrong = Color(red: 0.80, green: 0.83, blue: 0.88)
    static let fgDim = Color(red: 0.37, green: 0.40, blue: 0.45)

    static let doneCircle = Color(red: 0.247, green: 0.612, blue: 0.384)
    static let missCircle = Color(red: 0.710, green: 0.271, blue: 0.271)
    static let restCircle = Color(red: 0.36, green: 0.39, blue: 0.43)
    static let gold = Color(red: 0.78, green: 0.62, blue: 0.24)
    static let todayBlue = Color(red: 0.396, green: 0.569, blue: 0.741)

    static let cardRadius: CGFloat = 20
    static let innerRadius: CGFloat = 14
    static let chipRadius: CGFloat = 10

    static func color(for type: WorkoutType) -> Color {
        switch type {
        case .push: Color(red: 0.78, green: 0.57, blue: 0.35)
        case .pull: Color(red: 0.42, green: 0.61, blue: 0.80)
        case .leg: Color(red: 0.32, green: 0.68, blue: 0.47)
        case .legcore: Color(red: 0.44, green: 0.65, blue: 0.40)
        case .core: Color(red: 0.68, green: 0.59, blue: 0.38)
        case .upper: Color(red: 0.39, green: 0.60, blue: 0.73)
        case .full: Color(red: 0.33, green: 0.66, blue: 0.66)
        case .skill: Color(red: 0.60, green: 0.50, blue: 0.78)
        case .rest: Color(red: 0.43, green: 0.46, blue: 0.51)
        case .sick: Color(red: 0.43, green: 0.46, blue: 0.51)
        case .miss: Color(red: 0.68, green: 0.32, blue: 0.32)
        }
    }

    static func color(forCategory cat: String) -> Color {
        if let wt = WorkoutType(rawValue: cat) {
            return color(for: wt)
        }
        return color(for: .rest)
    }

    static func categoryLabel(_ cat: String) -> String {
        if cat == "all" { return "Kaikki" }
        return WorkoutType(rawValue: cat)?.label ?? cat
    }

    static func pillarAccent(for cls: String, index: Int) -> Color {
        switch cls {
        case "p-str": return gold
        case "p-con": return color(for: .push)
        case "p-rec": return doneCircle
        default:
            let palette = [gold, color(for: .push), doneCircle]
            return palette[index % palette.count]
        }
    }

    static func glassRim(accent: Color? = nil, strong: Bool = false) -> LinearGradient {
        let topColor = accent?.opacity(strong ? 0.55 : 0.38) ?? Color.white.opacity(strong ? 0.22 : 0.14)
        let midColor = accent?.opacity(0.14) ?? Color.white.opacity(0.05)
        let botColor = Color.white.opacity(0.025)
        return LinearGradient(
            colors: [topColor, midColor, botColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var glassSheen: LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.055), Color.white.opacity(0.012), Color.clear],
            startPoint: .top,
            endPoint: .center
        )
    }
}

// MARK: - Apple TV Continuous Squircle + Liquid Glass Modifiers (Widget-safe)

struct CaliGlassCardModifier: ViewModifier {
    var radius: CGFloat = CaliTheme.cardRadius
    var accent: Color? = nil
    var strong: Bool = false
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .padding(padding)
            .background {
                ZStack {
                    shape.fill(CaliTheme.card)
                    shape.fill(CaliTheme.glassSheen)
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CaliTheme.glassRim(accent: accent, strong: strong), lineWidth: strong ? 1.15 : 0.9)
            }
            .shadow(color: Color.black.opacity(0.55), radius: 12, x: 0, y: 6)
    }
}

struct CaliGlassTileModifier: ViewModifier {
    var radius: CGFloat = CaliTheme.innerRadius
    var accent: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(CaliTheme.card2.opacity(0.88))
                    shape.fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.038), Color.clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CaliTheme.glassRim(accent: accent, strong: accent != nil), lineWidth: 0.85)
            }
    }
}

extension View {
    func caliGlassCard(radius: CGFloat = CaliTheme.cardRadius, accent: Color? = nil, strong: Bool = false, padding: CGFloat = 14) -> some View {
        modifier(CaliGlassCardModifier(radius: radius, accent: accent, strong: strong, padding: padding))
    }

    func caliGlassTile(radius: CGFloat = CaliTheme.innerRadius, accent: Color? = nil) -> some View {
        modifier(CaliGlassTileModifier(radius: radius, accent: accent))
    }

    /// Constrains content width cleanly on iPad while staying edge-to-edge with gentle insets on iPhone.
    func caliAdaptiveContainer(isRegular: Bool) -> some View {
        self
            .frame(maxWidth: isRegular ? 980 : .infinity)
            .padding(.horizontal, isRegular ? 22 : 12)
            .padding(.top, isRegular ? 10 : 6)
            .padding(.bottom, isRegular ? 116 : 108)
            .frame(maxWidth: .infinity)
    }
}

enum CaliDate {
    static let monthsFi = [
        "Tammikuu", "Helmikuu", "Maaliskuu", "Huhtikuu", "Toukokuu", "Kesäkuu",
        "Heinäkuu", "Elokuu", "Syyskuu", "Lokakuu", "Marraskuu", "Joulukuu"
    ]
    static let monthsShort = ["Tam", "Hel", "Maa", "Huh", "Tou", "Kes", "Hei", "Elo", "Syy", "Lok", "Mar", "Jou"]
    static let weekdaysShort = ["MA", "TI", "KE", "TO", "PE", "LA", "SU"]
    static let weekdaysSunFirst = ["Su", "Ma", "Ti", "Ke", "To", "Pe", "La"]

    static var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2 // Monday
        return c
    }

    static func iso(_ date: Date) -> String {
        let comps = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 2026, comps.month ?? 1, comps.day ?? 1)
    }

    static func parse(_ isoStr: String) -> Date? {
        let parts = isoStr.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return nil }
        return cal.date(from: DateComponents(year: y, month: m, day: d))
    }

    static func formatFi(_ isoStr: String) -> String {
        guard let d = parse(isoStr) else { return isoStr }
        let comps = cal.dateComponents([.weekday, .day, .month, .year], from: d)
        let wd = weekdaysSunFirst[((comps.weekday ?? 1) - 1) % 7]
        return "\(wd) \(comps.day ?? 1).\(comps.month ?? 1).\(comps.year ?? 2026)"
    }

    static func startOfWeekMonday(_ date: Date) -> Date {
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return cal.date(from: comps) ?? date
    }

    static func monthGridDates(year: Int, month: Int) -> [Date] {
        guard let first = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = cal.range(of: .day, in: .month, for: first) else { return [] }
        let wd = cal.component(.weekday, from: first) // 1=Sun, 2=Mon
        let offset = (wd + 5) % 7
        let total = offset + range.count > 35 ? 42 : 35
        guard let start = cal.date(byAdding: .day, value: -offset, to: first) else { return [] }
        return (0..<total).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
    }
}
