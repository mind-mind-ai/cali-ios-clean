import AuthenticationServices
import SwiftUI
import UIKit

private enum AuthMode: String, CaseIterable {
    case login = "Kirjaudu"
    case register = "Luo tili"
}

struct AuthScreen: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared

    @State private var mode: AuthMode = .login
    @State private var identifier = ""
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showLegacyPasscode = false
    @State private var passcode = ""
    @State private var showForgotSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image("pose-hero")
                    .resizable().scaledToFit()
                    .frame(width: 96, height: 118)
                    .padding(.top, 18)

                VStack(spacing: 4) {
                    Text("CALI · Calisthenics")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Text("Oma treenikalenteri, taitopuu ja ajastin synkronoituna laitteillesi.")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 14) {
                    if !showLegacyPasscode {
                        Picker("Tila", selection: $mode) {
                            ForEach(AuthMode.allCases, id: \.self) { m in
                                Text(m.rawValue).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: mode) { _, _ in store.loginError = "" }

                        if mode == .login {
                            loginFields
                        } else {
                            registerFields
                        }

                        // Modern one-tap automatic account providers (active once configured on backend)
                        if store.authConfig.appleEnabled || store.authConfig.googleEnabled {
                            HStack(spacing: 10) {
                                Rectangle().fill(CaliTheme.border).frame(height: 1)
                                Text("tai jatka suoraan")
                                    .font(.caption2)
                                    .foregroundStyle(CaliTheme.fgDim)
                                Rectangle().fill(CaliTheme.border).frame(height: 1)
                            }
                            .padding(.vertical, 2)

                            if store.authConfig.appleEnabled {
                                SignInWithAppleButton(.continue) { request in
                                    request.requestedScopes = [.fullName, .email]
                                } onCompletion: { result in
                                    handleAppleResult(result)
                                }
                                .signInWithAppleButtonStyle(.whiteOutline)
                                .frame(height: 46)
                                .clipShape(Capsule(style: .continuous))
                            }

                            if store.authConfig.googleEnabled {
                                Button {
                                    startGoogleSignIn()
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "g.circle.fill")
                                            .font(.body)
                                        Text("Jatka Google-tilillä")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    .foregroundStyle(CaliTheme.fgStrong)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 46)
                                    .caliGlassTile(radius: 23, accent: CaliTheme.todayBlue)
                                }
                                .buttonStyle(.plain)
                                .disabled(store.isLoggingIn)
                            }
                        }
                    } else {
                        legacyPasscodeFields
                    }

                    if !store.loginError.isEmpty {
                        Text(store.loginError)
                            .font(.caption)
                            .foregroundStyle(CaliTheme.missCircle)
                            .multilineTextAlignment(.center)
                    }
                }
                .caliGlassCard(strong: true, padding: 18)
                .frame(maxWidth: 380)

                HStack(spacing: 16) {
                    if store.authConfig.passcodeLoginEnabled {
                        Button(showLegacyPasscode ? "Käyttäjätunnus & salasana" : "Omistajan tunnuskoodi") {
                            store.loginError = ""
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showLegacyPasscode.toggle()
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                    }
                    Link("Tietosuoja", destination: store.baseURL.appendingPathComponent("privacy"))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                    Link("Tuki", destination: store.baseURL.appendingPathComponent("support"))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                }
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
        }
        .background(CaliTheme.bg.ignoresSafeArea())
        .task { await store.fetchAuthConfig() }
        .sheet(isPresented: $showForgotSheet) {
            ForgotPasswordSheet()
                .environmentObject(store)
        }
    }

    private var loginFields: some View {
        VStack(spacing: 10) {
            TextField("Käyttäjätunnus tai sähköposti", text: $identifier)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            SecureField("Salasana", text: $password)
                .textContentType(.password)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { submitLogin() }
                .padding(13)
                .caliGlassTile(radius: 14)

            Button { submitLogin() } label: {
                Text(store.isLoggingIn ? lang.t("Kirjaudutaan…") : lang.t("Kirjaudu sisään"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.doneCircle.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
            }
            .disabled(store.isLoggingIn || identifier.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)

            HStack {
                Button("Unohtuiko salasana?") {
                    showForgotSheet = true
                }
                .font(.caption)
                .foregroundStyle(CaliTheme.todayBlue)
                Spacer()
            }
            .padding(.top, 2)
        }
    }

    private var registerFields: some View {
        VStack(spacing: 10) {
            TextField("Käyttäjätunnus (3–28 merkkiä)", text: $username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            TextField("Sähköposti (salasanan palautukseen)", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            SecureField("Salasana (väh. 8 merkkiä)", text: $password)
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { submitRegister() }
                .padding(13)
                .caliGlassTile(radius: 14)

            Button { submitRegister() } label: {
                Text(store.isLoggingIn ? "Luodaan tiliä…" : "Luo CALI-tili")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.doneCircle.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
            }
            .disabled(store.isLoggingIn || username.trimmingCharacters(in: .whitespaces).count < 3 || !email.contains("@") || password.count < 8)

            Text("iOS ehdottaa vahvaa salasanaa ja tallentaa sen iCloud-avainnippuun automaattisesti.")
                .font(.caption2)
                .foregroundStyle(CaliTheme.fgDim)
                .multilineTextAlignment(.center)
        }
    }

    private var legacyPasscodeFields: some View {
        VStack(spacing: 10) {
            Text("Pääkäyttäjän tunnuskoodi (nykyinen arkisto)")
                .font(.caption)
                .foregroundStyle(CaliTheme.fgDim)

            SecureField(lang.t("Tunnuskoodi"), text: $passcode)
                .textContentType(.password)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit {
                    guard !store.isLoggingIn && !passcode.isEmpty else { return }
                    Task { await store.login(passcode: passcode) }
                }
                .padding(13)
                .caliGlassTile(radius: 14)

            Button {
                Task { await store.login(passcode: passcode) }
            } label: {
                Text(store.isLoggingIn ? lang.t("Kirjaudutaan…") : "Kirjaudu tunnuskoodilla")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.doneCircle.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
            }
            .disabled(store.isLoggingIn || passcode.isEmpty)
        }
    }

    private func submitLogin() {
        guard !store.isLoggingIn else { return }
        Task { await store.login(identifier: identifier, password: password) }
    }

    private func submitRegister() {
        guard !store.isLoggingIn else { return }
        Task { await store.register(username: username, email: email, password: password) }
    }

    private func handleAppleResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let cred = auth.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = cred.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8) else {
                store.loginError = "Apple-tunnistautumistieto puuttuu."
                return
            }
            let fullName = [cred.fullName?.givenName, cred.fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
            Task { await store.signInWithApple(identityToken: idToken, fullName: fullName) }
        case .failure:
            store.loginError = "Apple-kirjautuminen peruutettiin."
        }
    }

    private func startGoogleSignIn() {
        let clientId = store.authConfig.googleClientId
        guard !clientId.isEmpty else {
            store.loginError = "Google-kirjautuminen ei ole vielä määritetty."
            return
        }
        let nonce = UUID().uuidString.replacingOccurrences(of: "-", with: "")
        var comps = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")
        comps?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: "cali://oauth/google"),
            URLQueryItem(name: "response_type", value: "id_token"),
            URLQueryItem(name: "scope", value: "openid email profile"),
            URLQueryItem(name: "nonce", value: nonce)
        ]
        guard let url = comps?.url else { return }
        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "cali") { callbackURL, error in
            Task { @MainActor in
                if error != nil { return }
                guard let frag = callbackURL?.fragment else {
                    store.loginError = "Google-vastaus puuttui."
                    return
                }
                let params = frag.split(separator: "&").reduce(into: [String: String]()) { acc, pair in
                    let kv = pair.split(separator: "=", maxSplits: 1)
                    if kv.count == 2 {
                        acc[String(kv[0])] = String(kv[1]).removingPercentEncoding ?? String(kv[1])
                    }
                }
                if let idTok = params["id_token"], !idTok.isEmpty {
                    await store.signInWithGoogle(idToken: idTok)
                } else {
                    store.loginError = "Google id_token puuttui."
                }
            }
        }
        session.presentationContextProvider = WebAuthContextProvider.shared
        session.prefersEphemeralWebBrowserSession = false
        session.start()
    }
}

@MainActor
final class WebAuthContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = WebAuthContextProvider()
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }
}

// MARK: - Forgot Password Sheet

struct ForgotPasswordSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var code = ""
    @State private var newPassword = ""
    @State private var step2Visible = false
    @State private var isBusy = false
    @State private var message = ""
    @State private var isError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Syötä tilisi sähköpostiosoite. Lähetämme sinulle 6-numeroisen palautuskoodin (voimassa 15 min).")
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)

                    TextField("Sähköpostiosoite", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(12)
                        .caliGlassTile(radius: 12)

                    Button {
                        Task {
                            isBusy = true
                            let (ok, msg) = await store.requestPasswordReset(email: email)
                            isBusy = false
                            message = msg
                            isError = !ok
                            if ok { step2Visible = true }
                        }
                    } label: {
                        Text(isBusy ? "Lähetetään…" : "Lähetä palautuskoodi")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(CaliPillButtonStyle(primary: true))
                    .disabled(isBusy || !email.contains("@"))

                    if step2Visible {
                        Divider().overlay(CaliTheme.border)

                        TextField("6-numeroinen koodi", text: $code)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .padding(12)
                            .caliGlassTile(radius: 12)

                        SecureField("Uusi salasana (väh. 8 merkkiä)", text: $newPassword)
                            .textContentType(.newPassword)
                            .padding(12)
                            .caliGlassTile(radius: 12)

                        Button {
                            Task {
                                isBusy = true
                                let err = await store.confirmPasswordReset(email: email, code: code, newPassword: newPassword)
                                isBusy = false
                                if let err {
                                    message = err
                                    isError = true
                                } else {
                                    dismiss()
                                }
                            }
                        } label: {
                            Text("Vaihda salasana ja kirjaudu")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(CaliPillButtonStyle(primary: true))
                        .disabled(isBusy || code.count < 6 || newPassword.count < 8)
                    }

                    if !message.isEmpty {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(isError ? CaliTheme.missCircle : CaliTheme.doneCircle)
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .navigationTitle("Salasanan palautus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Sulje") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Account & Security Card (in StatsView)

struct AccountManagementCard: View {
    @EnvironmentObject var store: CaliStore
    @State private var showChangePassword = false
    @State private var showLinkCreds = false
    @State private var confirmDelete = false
    @State private var accountError = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TILI & TURVALLISUUS")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(CaliTheme.fgDim)

            if let u = store.currentUser {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.title2)
                        .foregroundStyle(CaliTheme.gold)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("@\(u.username)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                        Text(u.email.isEmpty ? "Ei sähköpostia vielä" : u.email)
                            .font(.caption2)
                            .foregroundStyle(CaliTheme.fgDim)
                    }
                    Spacer()
                }
                .padding(10)
                .caliGlassTile(radius: 12)

                HStack(spacing: 8) {
                    if u.hasPassword {
                        Button("Vaihda salasana") { showChangePassword = true }
                            .buttonStyle(CaliPillButtonStyle())
                    } else {
                        Button("Lisää tunnus & sähköposti") { showLinkCreds = true }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                    }
                    if !u.isOwner {
                        Button("Poista tili") { confirmDelete = true }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.missCircle)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .background(CaliTheme.missCircle.opacity(0.14))
                            .clipShape(Capsule(style: .continuous))
                    }
                }
            }

            HStack(spacing: 14) {
                Link("Tietosuojaseloste", destination: store.baseURL.appendingPathComponent("privacy"))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.todayBlue)
                Link("Tuki", destination: store.baseURL.appendingPathComponent("support"))
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.todayBlue)
            }

            if !accountError.isEmpty {
                Text(accountError).font(.caption2).foregroundStyle(CaliTheme.missCircle)
            }
        }
        .caliGlassCard()
        .task {
            if store.currentUser == nil { await store.fetchProfile() }
        }
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordSheet().environmentObject(store)
        }
        .sheet(isPresented: $showLinkCreds) {
            LinkCredentialsSheet().environmentObject(store)
        }
        .alert("Poistetaanko tili pysyvästi?", isPresented: $confirmDelete) {
            Button("Poista tili ja tiedot", role: .destructive) {
                Task {
                    if let err = await store.deleteAccount() {
                        accountError = err
                    }
                }
            }
            Button("Peruuta", role: .cancel) {}
        } message: {
            Text("Kaikki treenimerkinnät, taidot, painotiedot ja kuvat poistetaan pysyvästi eikä niitä voi palauttaa.")
        }
    }
}

private struct ChangePasswordSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    @State private var currentPw = ""
    @State private var newPw = ""
    @State private var errorMsg = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Salasana") {
                    SecureField("Nykyinen salasana", text: $currentPw)
                        .textContentType(.password)
                    SecureField("Uusi salasana (väh. 8 merkkiä)", text: $newPw)
                        .textContentType(.newPassword)
                }
                if !errorMsg.isEmpty {
                    Text(errorMsg).font(.caption).foregroundStyle(CaliTheme.missCircle)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle("Vaihda salasana")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Peruuta") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tallenna") {
                        Task {
                            busy = true
                            let err = await store.changePassword(currentPassword: currentPw, newPassword: newPw)
                            busy = false
                            if let err { errorMsg = err } else { dismiss() }
                        }
                    }
                    .disabled(busy || currentPw.isEmpty || newPw.count < 8)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private struct LinkCredentialsSheet: View {
    @EnvironmentObject var store: CaliStore
    @Environment(\.dismiss) private var dismiss
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var errorMsg = ""
    @State private var busy = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Liitä omat kirjautumistunnukset") {
                    TextField("Käyttäjätunnus", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Sähköposti (palautukseen)", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Salasana (väh. 8 merkkiä)", text: $password)
                        .textContentType(.newPassword)
                }
                Text("Nykyiset treenisi ja kuvasi säilyvät täsmälleen ennallaan.")
                    .font(.caption2)
                    .foregroundStyle(CaliTheme.fgDim)
                if !errorMsg.isEmpty {
                    Text(errorMsg).font(.caption).foregroundStyle(CaliTheme.missCircle)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CaliTheme.bg)
            .navigationTitle("Liitä tunnus & sähköposti")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Peruuta") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tallenna") {
                        Task {
                            busy = true
                            let err = await store.linkCredentials(username: username, email: email, password: password)
                            busy = false
                            if let err { errorMsg = err } else { dismiss() }
                        }
                    }
                    .disabled(busy || username.count < 3 || !email.contains("@") || password.count < 8)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
