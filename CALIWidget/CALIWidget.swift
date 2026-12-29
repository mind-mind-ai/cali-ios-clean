import SwiftUI
import WidgetKit

struct CaliWidgetEntry: TimelineEntry {
    let date: Date
    let state: CaliState
}

struct CaliWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> CaliWidgetEntry {
        CaliWidgetEntry(date: Date(), state: CaliState.freshDefault())
    }

    func getSnapshot(in context: Context, completion: @escaping (CaliWidgetEntry) -> Void) {
        completion(CaliWidgetEntry(date: Date(), state: loadCachedState()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CaliWidgetEntry>) -> Void) {
        let state = loadCachedState()
        let now = Date()
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: [CaliWidgetEntry(date: now, state: state)], policy: .after(nextRefresh)))
    }

    private func loadCachedState() -> CaliState {
        if let defaults = UserDefaults(suiteName: CaliConstants.appGroupID),
           let raw = defaults.string(forKey: CaliConstants.sharedStateKey),
           let data = raw.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(CaliState.self, from: data) {
            return decoded
        }
        return CaliState.freshDefault()
    }
}

struct CaliWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CaliWidgetEntry

    var body: some View {
        let now = entry.date
        let y = CaliDate.cal.component(.year, from: now)
        let m = CaliDate.cal.component(.month, from: now)
        let todayKey = CaliDate.iso(now)
        let st = entry.state
        let nextT = st.nextRecommendedWorkout()
        let wkDone = weekDoneCount(st, now)
        let goal = max(1, st.settings.weeklyGoal)
        let mDone = monthDoneCount(st, y, m)

        Group {
            switch family {
            case .systemExtraLarge:
                extraLargeLayout(st: st, y: y, m: m, todayKey: todayKey, nextT: nextT, wkDone: wkDone, goal: goal, mDone: mDone)
            case .systemLarge:
                largeLayout(st: st, y: y, m: m, todayKey: todayKey, nextT: nextT, wkDone: wkDone, goal: goal, mDone: mDone)
            case .systemMedium:
                mediumLayout(st: st, y: y, m: m, todayKey: todayKey, nextT: nextT, wkDone: wkDone, goal: goal)
            default:
                smallLayout(st: st, y: y, m: m, todayKey: todayKey, nextT: nextT, wkDone: wkDone, goal: goal)
            }
        }
        .widgetURL(URL(string: "cali://today"))
        .containerBackground(Color.black, for: .widget)
    }

    private func extraLargeLayout(st: CaliState, y: Int, m: Int, todayKey: String, nextT: WorkoutType, wkDone: Int, goal: Int, mDone: Int) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("CALI · \(CaliDate.monthsFi[m - 1].uppercased()) \(String(y))")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Spacer()
                    Text("● \(mDone) tehty")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.doneCircle)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(CaliTheme.doneCircle.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                widgetGrid(st: st, y: y, m: m, todayKey: todayKey, compact: false)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SEURAAVA").font(.system(size: 9, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                        Text(nextT.shortLabel).font(.system(size: 18, weight: .heavy)).foregroundStyle(CaliTheme.color(for: nextT))
                        Text("Viikko \(wkDone)/\(goal)").font(.system(size: 10, weight: .bold)).foregroundStyle(CaliTheme.fg)
                    }
                    Spacer()
                    Image("pose-hero").resizable().scaledToFit().frame(width: 52, height: 68)
                }
                .padding(10)
                .caliGlassTile(radius: 13)

                if let sk = st.activeSkill {
                    let done = sk.steps.filter(\.done).count
                    let nxt = sk.steps.first(where: { !$0.done })
                    VStack(alignment: .leading, spacing: 4) {
                        Text("🎯 \(sk.name) (\(done)/\(sk.steps.count))")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(CaliTheme.gold)
                            .lineLimit(1)
                        ProgressView(value: Double(done), total: Double(max(1, sk.steps.count))).tint(CaliTheme.gold)
                        Text(nxt?.title ?? "Kaikki suoritettu! 🏆")
                            .font(.system(size: 10))
                            .foregroundStyle(CaliTheme.fg)
                            .lineLimit(2)
                    }
                    .padding(10)
                    .caliGlassTile(radius: 13, accent: CaliTheme.gold)
                }

                if !st.focusNotes.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("FOKUS").font(.system(size: 9, weight: .bold)).foregroundStyle(Color(red: 0.65, green: 0.44, blue: 0.59))
                        ForEach(st.focusNotes.prefix(3)) { fn in
                            Text("▸ \(fn.text)").font(.system(size: 10)).foregroundStyle(CaliTheme.fg).lineLimit(1)
                        }
                    }
                    .padding(9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .caliGlassTile(radius: 13)
                }
                Spacer(minLength: 0)
            }
            .frame(width: 205)
        }
        .padding(4)
    }

    private func largeLayout(st: CaliState, y: Int, m: Int, todayKey: String, nextT: WorkoutType, wkDone: Int, goal: Int, mDone: Int) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Image("pose-hero")
                    .resizable().scaledToFit()
                    .frame(width: 24, height: 24)
                    .padding(2)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 0.7))
                VStack(alignment: .leading, spacing: 1) {
                    Text("CALI · \(CaliDate.monthsFi[m - 1])").font(.system(size: 13, weight: .heavy)).foregroundStyle(CaliTheme.fgStrong)
                    Text("Seuraava: \(nextT.shortLabel) · \(mDone) tehty").font(.system(size: 9.5, weight: .semibold)).foregroundStyle(CaliTheme.color(for: nextT))
                }
                Spacer()
                Text("\(wkDone)/\(goal) vko")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(wkDone >= goal ? CaliTheme.doneCircle : CaliTheme.fgStrong)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(CaliTheme.card2)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            widgetGrid(st: st, y: y, m: m, todayKey: todayKey, compact: false)
            if let sk = st.activeSkill {
                let done = sk.steps.filter(\.done).count
                let nxt = sk.steps.first(where: { !$0.done })
                Text("🎯 \(sk.name) (\(done)/\(sk.steps.count))" + (nxt != nil ? " → \(nxt!.title)" : " 🏆"))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(CaliTheme.gold)
                    .lineLimit(1)
            }
        }
    }

    private func mediumLayout(st: CaliState, y: Int, m: Int, todayKey: String, nextT: WorkoutType, wkDone: Int, goal: Int) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("CALI · \(CaliDate.monthsFi[m - 1])").font(.system(size: 11, weight: .heavy)).foregroundStyle(CaliTheme.fgStrong)
                widgetGrid(st: st, y: y, m: m, todayKey: todayKey, compact: true)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("SEURAAVA").font(.system(size: 8, weight: .bold)).foregroundStyle(CaliTheme.fgDim)
                        Text(nextT.shortLabel).font(.system(size: 14, weight: .heavy)).foregroundStyle(CaliTheme.color(for: nextT))
                    }
                    Spacer()
                    Image("pose-hero").resizable().scaledToFit().frame(width: 28, height: 34)
                }
                Text("Viikko \(wkDone)/\(goal)").font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.fgStrong)
                ProgressView(value: min(1, Double(wkDone) / Double(goal))).tint(CaliTheme.doneCircle)
                if let sk = st.activeSkill {
                    let done = sk.steps.filter(\.done).count
                    Text("🎯 \(sk.name.split(separator: " ").first ?? "") \(done)/\(sk.steps.count)")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(CaliTheme.gold)
                        .lineLimit(1)
                }
            }
            .padding(8)
            .frame(width: 118)
            .caliGlassTile(radius: 13)
        }
    }

    private func smallLayout(st: CaliState, y: Int, m: Int, todayKey: String, nextT: WorkoutType, wkDone: Int, goal: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image("pose-hero")
                    .resizable().scaledToFit()
                    .frame(width: 15, height: 15)
                Text("CALI").font(.system(size: 11.5, weight: .heavy)).foregroundStyle(CaliTheme.fgStrong)
                Spacer()
                Text("\(wkDone)/\(goal)").font(.system(size: 9.5, weight: .bold)).foregroundStyle(CaliTheme.doneCircle)
            }
            widgetGrid(st: st, y: y, m: m, todayKey: todayKey, compact: true)
            Text("→ \(nextT.shortLabel)")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(CaliTheme.color(for: nextT))
        }
    }

    private func widgetGrid(st: CaliState, y: Int, m: Int, todayKey: String, compact: Bool) -> some View {
        let dates = CaliDate.monthGridDates(year: y, month: m)
        let rows = stride(from: 0, to: dates.count, by: 7).map { Array(dates[$0..<min($0 + 7, dates.count)]) }
        let isSixRows = rows.count >= 6
        let spacing: CGFloat = compact ? (isSixRows ? 1.5 : 2) : (isSixRows ? 2.5 : 3.5)
        let cellMinH: CGFloat = compact ? (isSixRows ? 12 : 14) : (isSixRows ? 22 : 27)

        return VStack(spacing: spacing) {
            HStack(spacing: spacing) {
                ForEach(CaliDate.weekdaysShort, id: \.self) { wd in
                    Text(wd)
                        .font(.system(size: compact ? 6.5 : 8, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { d in
                        let key = CaliDate.iso(d)
                        let e = st.days[key]
                        let inM = CaliDate.cal.component(.month, from: d) == m
                        let isToday = key == todayKey
                        let wt = e?.workoutType

                        VStack(alignment: .leading, spacing: 0.5) {
                            HStack(spacing: 1) {
                                Text(inM ? "\(CaliDate.cal.component(.day, from: d))" : "")
                                    .font(.system(size: compact ? 7 : 8, weight: isToday ? .bold : .medium).monospacedDigit())
                                    .foregroundStyle(isToday ? CaliTheme.fgStrong : CaliTheme.fgDim)
                                Spacer(minLength: 0)
                                if inM, let wt {
                                    Text(e?.pr == true ? "★" : "●")
                                        .font(.system(size: compact ? 6.5 : 7.5, weight: .bold))
                                        .foregroundStyle(e?.pr == true ? CaliTheme.gold : (wt.isDone ? CaliTheme.doneCircle : (wt == .rest ? CaliTheme.restCircle : CaliTheme.missCircle)))
                                }
                            }
                            if !compact, inM, let wt, !wt.shortLabel.isEmpty {
                                Text(wt.shortLabel)
                                    .font(.system(size: isSixRows ? 6.5 : 7.5, weight: .bold))
                                    .foregroundStyle(CaliTheme.color(for: wt))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                            }
                        }
                        .padding(compact ? 1.5 : 2.5)
                        .frame(maxWidth: .infinity, minHeight: cellMinH, maxHeight: .infinity, alignment: .topLeading)
                        .background(isToday ? Color(red: 0.06, green: 0.12, blue: 0.20) : (inM ? CaliTheme.card2 : Color.black))
                        .clipShape(RoundedRectangle(cornerRadius: compact ? 4 : 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: compact ? 4 : 6, style: .continuous)
                                .stroke(isToday ? CaliTheme.todayBlue : (e?.pr == true ? CaliTheme.gold : (wt?.isDone == true ? CaliTheme.doneCircle.opacity(0.35) : CaliTheme.border)), lineWidth: isToday ? 1 : 0.5)
                        )
                    }
                }
            }
        }
    }

    private func weekDoneCount(_ st: CaliState, _ now: Date) -> Int {
        let mon = CaliDate.startOfWeekMonday(now)
        return (0..<7).reduce(0) { acc, i in
            guard let d = CaliDate.cal.date(byAdding: .day, value: i, to: mon),
                  let e = st.days[CaliDate.iso(d)], e.workoutType.isDone else { return acc }
            return acc + 1
        }
    }

    private func monthDoneCount(_ st: CaliState, _ y: Int, _ m: Int) -> Int {
        let pref = String(format: "%04d-%02d-", y, m)
        return st.days.filter { $0.key.hasPrefix(pref) && $0.value.workoutType.isDone }.count
    }
}

@main
struct CALIWidgetBundle: WidgetBundle {
    var body: some Widget {
        CALIWidget()
    }
}

struct CALIWidget: Widget {
    let kind: String = "CALIWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CaliWidgetProvider()) { entry in
            CaliWidgetView(entry: entry)
        }
        .configurationDisplayName("CALI · Calisthenics")
        .description("OLED-kalenteri, seuraava treeni, viikkotavoite ja aktiivinen taito.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
    }
}
