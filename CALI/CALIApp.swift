import SwiftUI
import UIKit

enum MainTab: String, CaseIterable {
    case calendar, timer, skills, stats, media

    var icon: String {
        switch self {
        case .calendar: "calendar"
        case .skills: "scope"
        case .timer: "timer"
        case .media: "photo.on.rectangle.angled"
        case .stats: "chart.bar.xaxis"
        }
    }

    var title: String {
        switch self {
        case .calendar: "Kalenteri"
        case .skills: "Taidot"
        case .timer: "Ajastin"
        case .media: "Kuvat"
        case .stats: "Tilastot"
        }
    }
}

@main
struct CALIApp: App {
    @StateObject private var store = CaliStore()
    @StateObject private var timer = TimerController()
    @StateObject private var guided = GuidedWorkoutController()

    init() {
        _ = NotificationManager.shared
        _ = CalmSoundEngine.shared
    }

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(store)
                .environmentObject(timer)
                .environmentObject(guided)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootContainerView: View {
    @EnvironmentObject var store: CaliStore
    @EnvironmentObject var timer: TimerController
    @EnvironmentObject var guided: GuidedWorkoutController
    @ObservedObject private var notif = NotificationManager.shared
    @ObservedObject private var lang = LanguageManager.shared
    @ObservedObject private var personal = PersonalizationManager.shared
    @Environment(\.horizontalSizeClass) private var sizeClass

    @AppStorage("cali.hasSeenOnboarding") private var hasSeenOnboarding: Bool = false
    @State private var activeTab: MainTab = .calendar
    @State private var externalEditDateKey: String?
    @State private var showNotificationsSheet = false
    @State private var showLanguageSheet = false
    @State private var showPersonalizationSheet = false
    @State private var showOnboardingSheet = false
    @State private var showFeedbackSheet = false
    @State private var showTopBarMenu = false
    @State private var showLogoutConfirm = false
    @Namespace private var dockNamespace

    private var isRegular: Bool { sizeClass == .regular }

    var body: some View {
        ZStack {
            CaliTheme.bg.ignoresSafeArea()

            if !store.isAuthenticated {
                LocalAuthView()
            } else {
                ZStack(alignment: .bottom) {
                    VStack(spacing: 0) {
                        topBar
                        ZStack {
                            switch activeTab {
                            case .calendar:
                                CalendarView(
                                    onOpenSkills: { selectTab(.skills) },
                                    onStartGuidedWorkout: { type, dateKey in
                                        openGuidedWorkout(for: type, dateKey: dateKey)
                                    },
                                    externalEditDateKey: $externalEditDateKey
                                )
                            case .skills:
                                SkillsView()
                            case .timer:
                                TimerView(timer: timer)
                            case .media:
                                MediaGuideView()
                            case .stats:
                                StatsView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }

                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        liquidGlassDock
                    }
                    .ignoresSafeArea(.keyboard, edges: .bottom)
                }
            }
        }
        .sheet(isPresented: $showNotificationsSheet) {
            NotificationSettingsSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showLanguageSheet) {
            LanguagePickerSheet()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPersonalizationSheet) {
            PersonalizationSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showOnboardingSheet) {
            FirstLaunchOnboardingSheet {
                hasSeenOnboarding = true
            }
        }
        .sheet(isPresented: $showFeedbackSheet) {
            FeedbackAndReviewSheet {
                showOnboardingSheet = true
            }
        }
        .onAppear {
            if store.isAuthenticated && !hasSeenOnboarding {
                showOnboardingSheet = true
            }
        }
        .onChange(of: store.isAuthenticated) { _, authed in
            if authed && !hasSeenOnboarding {
                showOnboardingSheet = true
            }
        }
        .alert(lang.t("Kirjaudutaanko ulos?"), isPresented: $showLogoutConfirm) {
            Button(lang.t("Kirjaudu ulos"), role: .destructive) {
                store.logout()
            }
            Button(lang.t("Peruuta"), role: .cancel) {}
        } message: {
            Text(lang.t("Voit kirjautua takaisin milloin tahansa."))
        }
        .environment(\.layoutDirection, lang.current == .ar ? .rightToLeft : .leftToRight)
        .id(lang.current)
        .onChange(of: personal.prefs.hiddenTabs) { _, _ in
            if !personal.isTabVisible(activeTab) {
                activeTab = .calendar
            }
        }
        .onOpenURL { url in
            handleDeepLink(url)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliOpenGuidedTab"))) { _ in
            CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .guided
            timer.mode = .guided
            selectTab(.timer)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliOpenIntervalTab"))) { _ in
            CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .interval
            timer.mode = .interval
            selectTab(.timer)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliOpenMusclesTab"))) { _ in
            CaliNavigationBridge.shared.pendingMediaSubTab = .muscles
            selectTab(.media)
            NotificationCenter.default.post(name: Notification.Name("caliSelectMusclesSubTab"), object: nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliOpenJumpRopeTab"))) { _ in
            CaliNavigationBridge.shared.pendingMediaSubTab = .muscles
            CaliNavigationBridge.shared.pendingAtlasMode = .jumpRope
            selectTab(.media)
            NotificationCenter.default.post(name: Notification.Name("caliSelectMusclesSubTab"), object: nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("caliOpenProgramsTab"))) { _ in
            CaliNavigationBridge.shared.pendingMediaSubTab = .muscles
            CaliNavigationBridge.shared.pendingAtlasMode = .packages
            selectTab(.media)
            NotificationCenter.default.post(name: Notification.Name("caliSelectMusclesSubTab"), object: nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: .caliOpenTodayEditor)) { _ in
            guard store.isAuthenticated else { return }
            selectTab(.calendar)
            externalEditDateKey = CaliDate.iso(Date())
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            timer.reconcileAfterBackground()
            guided.reconcileAfterBackground()
            Task {
                await notif.refreshAuthorizationStatus()
            }
        }
    }

    private func openGuidedWorkout(for type: WorkoutType, dateKey: String) {
        guided.prepareForCalendar(type: type, state: store.state, dateKey: dateKey)
        CaliNavigationBridge.shared.allowHiddenTimerModeOnce = .guided
        timer.mode = .guided
        selectTab(.timer)
    }

    private func selectTab(_ tab: MainTab) {
        guard tab != activeTab else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            activeTab = tab
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard store.isAuthenticated, url.scheme == "cali" else { return }
        switch url.host {
        case "today":
            selectTab(.calendar)
            externalEditDateKey = CaliDate.iso(Date())
        case "day":
            let key = url.lastPathComponent
            if CaliDate.parse(key) != nil {
                selectTab(.calendar)
                externalEditDateKey = key
            }
        case "timer":
            selectTab(.timer)
        case "skills":
            selectTab(.skills)
        case "media":
            selectTab(.media)
        case "stats":
            selectTab(.stats)
        case "notifications":
            showNotificationsSheet = true
        default:
            selectTab(.calendar)
        }
    }

    // MARK: - Sleek Liquid Glass Top Bar

    private var topBar: some View {
        HStack(spacing: 10) {
            Image("pose-hero")
                .resizable().scaledToFit()
                .frame(width: 30, height: 30)
                .padding(4)
                .background {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(CaliTheme.card2)
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CaliTheme.glassSheen))
                }
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(CaliTheme.glassRim(strong: true), lineWidth: 1))

            Text("CALI")
                .font(.headline.weight(.bold))
                .foregroundStyle(CaliTheme.fgStrong)

            Spacer()

            // Live mini timer pill in header when running outside Timer tab
            if (timer.isAnyRunning || guided.isSessionActive) && activeTab != .timer {
                Button {
                    if guided.isSessionActive && !timer.isAnyRunning {
                        timer.mode = .guided
                    }
                    selectTab(.timer)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "timer")
                            .font(.system(size: 11, weight: .bold))
                        Text(timer.isAnyRunning ? timer.dockBadgeText : guided.dockBadgeText)
                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                    }
                    .foregroundStyle(CaliTheme.gold)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(CaliTheme.gold.opacity(0.16))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: true), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            if showTopBarMenu {
                HStack(spacing: 8) {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { showTopBarMenu = false }
                        showLanguageSheet = true
                    } label: {
                        VStack(spacing: -1) {
                            Text(lang.current.flag)
                                .font(.system(size: 12.5))
                                .lineLimit(1)
                            Text(lang.current.shortCode)
                                .font(.system(size: 7.5, weight: .bold))
                                .foregroundStyle(CaliTheme.fgStrong)
                                .lineLimit(1)
                        }
                        .frame(width: 34, height: 34)
                        .background {
                            Circle()
                                .fill(CaliTheme.card2)
                                .overlay(Circle().fill(CaliTheme.glassSheen))
                        }
                        .overlay(Circle().strokeBorder(CaliTheme.glassRim(accent: CaliTheme.todayBlue, strong: false), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.t("Valitse kieli"))

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { showTopBarMenu = false }
                        showPersonalizationSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(personal.prefs.quickHideControls || personal.totalHiddenCount > 0 ? CaliTheme.gold : CaliTheme.fg)
                                .frame(width: 32, height: 32)
                                .background {
                                    Circle()
                                        .fill(CaliTheme.card2)
                                        .overlay(Circle().fill(CaliTheme.glassSheen))
                                }
                                .overlay(Circle().strokeBorder(CaliTheme.glassRim(accent: personal.prefs.quickHideControls ? CaliTheme.gold : nil, strong: personal.prefs.quickHideControls), lineWidth: 0.9))

                            if personal.prefs.quickHideControls {
                                Circle()
                                    .fill(CaliTheme.gold)
                                    .frame(width: 7, height: 7)
                                    .offset(x: 1, y: -1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Oma näkymä ja piilotus")

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { showTopBarMenu = false }
                        showFeedbackSheet = true
                    } label: {
                        Image(systemName: "star.bubble")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(CaliTheme.fg)
                            .frame(width: 32, height: 32)
                            .background {
                                Circle()
                                    .fill(CaliTheme.card2)
                                    .overlay(Circle().fill(CaliTheme.glassSheen))
                            }
                            .overlay(Circle().strokeBorder(CaliTheme.glassRim(), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.t("Palaute ja arvostelu"))

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { showTopBarMenu = false }
                        showNotificationsSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: notif.anyRoutineEnabled ? "bell.badge.fill" : "bell")
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(notif.anyRoutineEnabled && notif.authStatus == .authorized ? CaliTheme.gold : CaliTheme.fg)
                                .frame(width: 32, height: 32)
                                .background {
                                    Circle()
                                        .fill(CaliTheme.card2)
                                        .overlay(Circle().fill(CaliTheme.glassSheen))
                                }
                                .overlay(Circle().strokeBorder(CaliTheme.glassRim(), lineWidth: 0.9))

                            if notif.authStatus == .notDetermined {
                                Circle()
                                    .fill(CaliTheme.gold)
                                    .frame(width: 7, height: 7)
                                    .offset(x: 1, y: -1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.t("Ilmoitusasetukset"))

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { showTopBarMenu = false }
                        showLogoutConfirm = true
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(CaliTheme.fg)
                            .frame(width: 32, height: 32)
                            .background {
                                Circle()
                                    .fill(CaliTheme.card2)
                                    .overlay(Circle().fill(CaliTheme.glassSheen))
                            }
                            .overlay(Circle().strokeBorder(CaliTheme.glassRim(), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.t("Kirjaudu ulos"))
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    showTopBarMenu.toggle()
                }
            } label: {
                Image(systemName: showTopBarMenu ? "xmark" : "gearshape.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(showTopBarMenu ? CaliTheme.gold : CaliTheme.fgStrong)
                    .frame(width: 34, height: 34)
                    .background {
                        Circle()
                            .fill(CaliTheme.card2)
                            .overlay(Circle().fill(CaliTheme.glassSheen))
                    }
                    .overlay(Circle().strokeBorder(CaliTheme.glassRim(accent: showTopBarMenu ? CaliTheme.gold : nil, strong: showTopBarMenu), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(lang.t("Asetukset"))
        }
        .frame(maxWidth: isRegular ? 980 : .infinity)
        .padding(.horizontal, isRegular ? 22 : 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                Color.black.opacity(0.86)
                Rectangle().fill(.ultraThinMaterial.opacity(0.25))
            }
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(LinearGradient(colors: [Color.white.opacity(0.04), Color.white.opacity(0.11), Color.white.opacity(0.04)], startPoint: .leading, endPoint: .trailing))
                .frame(height: 0.7)
        }
    }

    // MARK: - Ultra-Translucent Liquid Glass Floating Bottom Dock

    private var liquidGlassDock: some View {
        let capsule = Capsule(style: .continuous)

        return HStack(spacing: isRegular ? 6 : 2) {
            ForEach(personal.visibleTabs, id: \.self) { tab in
                dockItem(tab)
            }
        }
        .padding(.horizontal, isRegular ? 8 : 5)
        .padding(.vertical, isRegular ? 6 : 5)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: isRegular ? 520 : 410)
        .background {
            ZStack {
                capsule.fill(.ultraThinMaterial)
                    .opacity(0.52)
                capsule.fill(Color.black.opacity(0.08))
                // Liquid Glass specular refraction sheen (top highlight + subtle bottom bounce)
                capsule.fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity(0.22), location: 0.0),
                            .init(color: Color.white.opacity(0.04), location: 0.34),
                            .init(color: Color.clear, location: 0.68),
                            .init(color: Color.white.opacity(0.07), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .clipShape(capsule)
        .overlay {
            capsule.strokeBorder(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.42),
                        Color.white.opacity(0.14),
                        Color.white.opacity(0.06),
                        Color.white.opacity(0.24)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.85
            )
        }
        .shadow(color: Color.black.opacity(0.38), radius: 16, x: 0, y: 6)
        .padding(.horizontal, isRegular ? 24 : 12)
        .padding(.bottom, isRegular ? 14 : 6)
    }

    private func dockItem(_ tab: MainTab) -> some View {
        let isSel = activeTab == tab
        let isTimer = tab == .timer
        let running = isTimer && (timer.isAnyRunning || guided.isSessionActive)
        let badgeText = timer.isAnyRunning ? timer.dockBadgeText : guided.dockBadgeText
        let activeAccent: Color = running ? CaliTheme.gold : (isTimer ? CaliTheme.doneCircle : Color.white)

        return Button {
            selectTab(tab)
        } label: {
            VStack(spacing: 3) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: tab.icon)
                        .font(.system(size: isTimer ? 19 : 17, weight: isSel ? .bold : .medium))
                        .foregroundStyle(
                            running
                                ? CaliTheme.gold
                                : (isSel ? Color.white : Color.white.opacity(0.74))
                        )
                        .frame(height: 22)

                    if running && !badgeText.isEmpty {
                        Text(badgeText)
                            .font(.system(size: 8.5, weight: .heavy).monospacedDigit())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 4.5).padding(.vertical, 1)
                            .background(CaliTheme.gold)
                            .clipShape(Capsule())
                            .offset(x: 13, y: -6)
                    }
                }

                Text(lang.tabTitle(tab))
                    .font(.system(size: isRegular ? 10.5 : 9.5, weight: isSel ? .semibold : .medium))
                    .foregroundStyle(isSel ? Color.white : Color.white.opacity(0.72))
                    .lineLimit(1)
            }
            .padding(.vertical, isRegular ? 8 : 7)
            .frame(maxWidth: .infinity)
            .background {
                if isSel {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [activeAccent.opacity(running ? 0.24 : 0.14), activeAccent.opacity(running ? 0.08 : 0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay {
                            Capsule(style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.42), activeAccent.opacity(0.22), Color.white.opacity(0.10)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.85
                                )
                        }
                        .matchedGeometryEffect(id: "activeDockGlassPill", in: dockNamespace)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
