import SwiftUI
import UIKit
import StoreKit

// MARK: - First-Launch Onboarding Sheet (Skippable with X)

struct FirstLaunchOnboardingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var lang = LanguageManager.shared
    let onFinish: () -> Void

    @State private var page: Int = 0

    private struct Slide: Identifiable {
        let id: Int
        let icon: String
        let title: String
        let subtitle: String
        let bullets: [String]
        let accent: Color
    }

    private var slides: [Slide] {
        [
            Slide(
                id: 0,
                icon: "figure.gymnastics",
                title: "Tervetuloa CALIin",
                subtitle: "Oma calisthenics-treenikirjasi — nopea, selkeä ja täysin paikallinen.",
                bullets: [
                    "Merkitse treenit kalenteriin parilla napautuksella",
                    "Kaikki tiedot pysyvät turvallisesti omalla laitteellasi",
                    "Voit piilottaa tai muokata mitä tahansa näkymää"
                ],
                accent: CaliTheme.gold
            ),
            Slide(
                id: 1,
                icon: "timer",
                title: "Ajastin & Ohjatut treenit",
                subtitle: "Pidä tahti ja lepotauot kohdallaan ilman säätöä.",
                bullets: [
                    "Lepoajastin, intervallit ja hyppynaruajastin",
                    "Valmiit ohjatut treenit suoraan kalenterista",
                    "Rauhalliset äänimerkit myös taustalla"
                ],
                accent: CaliTheme.todayBlue
            ),
            Slide(
                id: 2,
                icon: "figure.strengthtraining.traditional",
                title: "Lihaskartta & 95+ liikettä",
                subtitle: "Valitse lihasryhmä, katso animaatio ja opi tekniikka.",
                bullets: [
                    "Kuratoitu calisthenics-kirjasto: tunnetuimmat liikkeet ensin",
                    "Jokaisessa liikkeessä animaatio ja vaiheittaiset ohjeet",
                    "Seuraa taitopolkuja (Muscle-Up, Planche, Lever, Handstand)"
                ],
                accent: CaliTheme.doneCircle
            ),
            Slide(
                id: 3,
                icon: "photo.on.rectangle.angled",
                title: "Kehityskuvat & Some-jako",
                subtitle: "Tallenna edistymisesi ja jaa halutessasi stoorina.",
                bullets: [
                    "Ennen / nyt -vertailu suoraan Kuvat-välilehdellä",
                    "Jaa 9:16 Story- tai 1:1 Post-muodossa mihin tahansa someen",
                    "Lisää halutessasi CALI-leima, päivämäärä ja oma teksti"
                ],
                accent: CaliTheme.color(for: .skill)
            )
        ]
    }

    var body: some View {
        ZStack {
            CaliTheme.bg.ignoresSafeArea()

            VStack(spacing: 16) {
                // Top bar with explicit X close button to skip immediately
                HStack {
                    Text(lang.t("PIKAOPAS"))
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(CaliTheme.fgDim)

                    Spacer()

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        finish()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(width: 34, height: 34)
                            .background(CaliTheme.card2)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(CaliTheme.glassRim(strong: true), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang.t("Sulje ohje ja aloita treeni"))
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                TabView(selection: $page) {
                    ForEach(slides) { slide in
                        VStack(spacing: 18) {
                            Spacer(minLength: 4)

                            ZStack {
                                Circle()
                                    .fill(slide.accent.opacity(0.14))
                                    .frame(width: 88, height: 88)
                                    .overlay(Circle().strokeBorder(slide.accent.opacity(0.45), lineWidth: 1.2))
                                Image(systemName: slide.icon)
                                    .font(.system(size: 36, weight: .semibold))
                                    .foregroundStyle(slide.accent)
                            }

                            VStack(spacing: 8) {
                                Text(lang.t(slide.title))
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(CaliTheme.fgStrong)
                                    .multilineTextAlignment(.center)

                                Text(lang.t(slide.subtitle))
                                    .font(.subheadline)
                                    .foregroundStyle(CaliTheme.fgDim)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 12)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(slide.bullets, id: \.self) { bullet in
                                    HStack(alignment: .top, spacing: 10) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 14))
                                            .foregroundStyle(slide.accent)
                                            .padding(.top, 2)
                                        Text(lang.t(bullet))
                                            .font(.subheadline)
                                            .foregroundStyle(CaliTheme.fg)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(CaliTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))
                            .padding(.horizontal, 20)

                            Spacer(minLength: 8)
                        }
                        .tag(slide.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                // Bottom action buttons
                HStack(spacing: 12) {
                    if page < slides.count - 1 {
                        Button {
                            finish()
                        } label: {
                            Text(lang.t("Ohita"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgDim)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                page += 1
                            }
                        } label: {
                            Text(lang.t("Seuraava"))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CaliTheme.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            finish()
                        } label: {
                            Text(lang.t("Aloita treeni"))
                                .font(.headline.weight(.bold))
                                .foregroundStyle(Color.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(CaliTheme.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 22)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func finish() {
        onFinish()
        dismiss()
    }
}

// MARK: - Feedback & Rating Sheet

struct FeedbackAndReviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var lang = LanguageManager.shared
    let onOpenOnboarding: () -> Void

    @AppStorage("cali.userRating") private var savedRating: Int = 0
    @AppStorage("cali.lastFeedbackText") private var savedFeedbackText: String = ""

    @State private var rating: Int = 5
    @State private var category: String = "Yleinen"
    @State private var feedbackText: String = ""
    @State private var statusMessage: String = ""
    @State private var shareTextItem: String?

    private let categories = ["Yleinen", "Liikkeet", "Ulkoasu", "Bugi", "Ehdotus"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Star rating card
                    VStack(spacing: 12) {
                        Text(lang.t("Mitä pidät CALIsta?"))
                            .font(.headline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)

                        HStack(spacing: 12) {
                            ForEach(1...5, id: \.self) { star in
                                Button {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    rating = star
                                } label: {
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.system(size: 30))
                                        .foregroundStyle(star <= rating ? CaliTheme.gold : CaliTheme.fgDim)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Text(ratingLabel(rating))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(CaliTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))

                    // Category picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lang.t("AIHE"))
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(categories, id: \.self) { cat in
                                    Button {
                                        category = cat
                                    } label: {
                                        Text(lang.t(cat))
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(category == cat ? Color.black : CaliTheme.fg)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(category == cat ? CaliTheme.gold : CaliTheme.card2)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Feedback text input
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lang.t("PALAUTE TAI KEHITYSIDEA"))
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(CaliTheme.fgDim)

                        TextEditor(text: $feedbackText)
                            .frame(minHeight: 110)
                            .padding(8)
                            .scrollContentBackground(.hidden)
                            .background(CaliTheme.card)
                            .foregroundStyle(CaliTheme.fgStrong)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))
                    }

                    // Actions
                    VStack(spacing: 10) {
                        Button {
                            saveFeedback()
                        } label: {
                            Label(lang.t("Tallenna arvostelu"), systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.black)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(CaliTheme.gold)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            let summary = buildShareableFeedback()
                            saveFeedback()
                            shareTextItem = summary
                        } label: {
                            Label(lang.t("Lähetä / Jaa palaute"), systemImage: "paperplane.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgStrong)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CaliTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            requestSystemReview()
                        } label: {
                            Label(lang.t("Arvostele iOS:ssa"), systemImage: "star.bubble")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.fg)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CaliTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                onOpenOnboarding()
                            }
                        } label: {
                            Label(lang.t("Näytä pikaopas uudelleen"), systemImage: "book.pages")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.fgDim)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                    }

                    if !statusMessage.isEmpty {
                        Text(statusMessage)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.doneCircle)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg.ignoresSafeArea())
            .navigationTitle(lang.t("Palaute & Arvostelu"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lang.t("Sulje")) { dismiss() }
                }
            }
            .onAppear {
                if savedRating > 0 { rating = savedRating }
                if feedbackText.isEmpty && !savedFeedbackText.isEmpty {
                    feedbackText = savedFeedbackText
                }
            }
            .sheet(isPresented: Binding(
                get: { shareTextItem != nil },
                set: { if !$0 { shareTextItem = nil } }
            )) {
                if let text = shareTextItem {
                    ActivityShareSheet(items: [text])
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func ratingLabel(_ r: Int) -> String {
        switch r {
        case 1: lang.t("Tarvitsee paljon parannusta")
        case 2: lang.t("Vaatii säätöä")
        case 3: lang.t("Ihan ok")
        case 4: lang.t("Hyvä!")
        default: lang.t("Loistava!")
        }
    }

    private func saveFeedback() {
        savedRating = rating
        savedFeedbackText = feedbackText.trimmingCharacters(in: .whitespacesAndNewlines)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        statusMessage = "\(lang.t("Kiitos palautteestasi! ⭐")) (\(rating)/5 ★)"
    }

    private func buildShareableFeedback() -> String {
        let trimmed = feedbackText.trimmingCharacters(in: .whitespacesAndNewlines)
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.6"
        return """
        CALI (v\(version))
        \(rating)/5 ★ · \(lang.t(category))
        \(trimmed.isEmpty ? "—" : trimmed)
        """
    }

    private func requestSystemReview() {
        if let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
        statusMessage = lang.t("Arvostelupyyntö lähetetty.")
    }
}

// MARK: - Native UIActivityViewController Wrapper (Works with Instagram, Snapchat, WhatsApp, TikTok, etc.)

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
