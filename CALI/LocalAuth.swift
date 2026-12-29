import CommonCrypto
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import UIKit

// MARK: - Local Account Model & Secure Keychain + PBKDF2 Storage

struct LocalUserRecord: Codable, Identifiable, Equatable {
    let id: String
    var username: String
    var email: String
    var saltHex: String
    var hashHex: String
    var biometricEnabled: Bool
    var createdAt: Int64
}

struct LocalAuthVault: Codable {
    var users: [LocalUserRecord] = []
    var activeUserId: String? = nil
    var lastUserId: String? = nil
}

enum LocalAuthCrypto {
    static let pbkdf2Iterations: UInt32 = 120_000
    static let hashByteCount = 32

    static func randomHex(bytes count: Int) -> String? {
        var buf = [UInt8](repeating: 0, count: count)
        guard SecRandomCopyBytes(kSecRandomDefault, count, &buf) == errSecSuccess else { return nil }
        return buf.map { String(format: "%02x", $0) }.joined()
    }

    static func hexToBytes(_ hex: String) -> [UInt8]? {
        guard hex.count % 2 == 0 else { return nil }
        var out: [UInt8] = []
        out.reserveCapacity(hex.count / 2)
        var idx = hex.startIndex
        while idx < hex.endIndex {
            let next = hex.index(idx, offsetBy: 2)
            guard let b = UInt8(hex[idx..<next], radix: 16) else { return nil }
            out.append(b)
            idx = next
        }
        return out
    }

    static func deriveHashHex(password: String, saltHex: String) -> String? {
        guard let passData = password.data(using: .utf8),
              let saltBytes = hexToBytes(saltHex),
              !saltBytes.isEmpty else { return nil }

        var derived = [UInt8](repeating: 0, count: hashByteCount)
        let status = passData.withUnsafeBytes { passPtr in
            saltBytes.withUnsafeBytes { saltPtr in
                CCKeyDerivationPBKDF(
                    CCPBKDFAlgorithm(kCCPBKDF2),
                    passPtr.bindMemory(to: Int8.self).baseAddress,
                    passData.count,
                    saltPtr.bindMemory(to: UInt8.self).baseAddress,
                    saltBytes.count,
                    CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                    pbkdf2Iterations,
                    &derived,
                    hashByteCount
                )
            }
        }
        guard status == kCCSuccess else { return nil }
        return derived.map { String(format: "%02x", $0) }.joined()
    }

    static func constantTimeEquals(_ a: String, _ b: String) -> Bool {
        let ab = Array(a.utf8)
        let bb = Array(b.utf8)
        guard ab.count == bb.count, !ab.isEmpty else { return false }
        var diff: UInt8 = 0
        for i in 0..<ab.count {
            diff |= ab[i] ^ bb[i]
        }
        return diff == 0
    }
}

enum LocalAuthKeychain {
    private static let service = "com.example.cali.localauth"
    private static let account = "vault_v1"

    static func loadVault() -> LocalAuthVault {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let decoded = try? JSONDecoder().decode(LocalAuthVault.self, from: data) else {
            return LocalAuthVault()
        }
        return decoded
    }

    static func saveVault(_ vault: LocalAuthVault) -> Bool {
        guard let data = try? JSONEncoder().encode(vault) else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attrs: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
        }
        return false
    }
}

// MARK: - Biometric Helper (Face ID / Touch ID)

enum BiometricAuth {
    static var availableKindName: String? {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return nil
        }
        switch ctx.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return nil
        }
    }

    static var iconName: String {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return "lock.shield"
        }
        switch ctx.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        default: return "lock.shield"
        }
    }

    static func evaluate(reason: String) async -> Bool {
        let ctx = LAContext()
        ctx.localizedCancelTitle = "Peruuta"
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return false
        }
        return (try? await ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)) ?? false
    }
}

// MARK: - OLED Local Login & Sign-Up Screen

private enum LocalAuthTab: String, CaseIterable {
    case login = "Kirjaudu"
    case register = "Luo tili"
}

struct LocalAuthView: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared

    @State private var tab: LocalAuthTab = .login
    @State private var identifier = ""
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var enableBiometricsOnSignUp = true
    @State private var didAttemptAutoBiometric = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image("pose-hero")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 118)
                    .padding(.top, 22)

                VStack(spacing: 4) {
                    Text("CALI · Calisthenics")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(CaliTheme.fgStrong)
                    Text(L("Paikallinen suojattu tili — tietosi pysyvät yksityisinä laitteellasi."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 14) {
                    Picker(L("Tila"), selection: $tab) {
                        ForEach(LocalAuthTab.allCases, id: \.self) { m in
                            Text(L(m.rawValue)).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: tab) { _, _ in store.authError = "" }

                    if tab == .login {
                        loginForm
                    } else {
                        registerForm
                    }

                    if !store.authError.isEmpty {
                        Text(store.authError)
                            .font(.caption)
                            .foregroundStyle(CaliTheme.missCircle)
                            .multilineTextAlignment(.center)
                    }
                }
                .caliGlassCard(strong: true, padding: 18)
                .frame(maxWidth: 380)

                if let bioName = BiometricAuth.availableKindName,
                   store.canUseBiometricUnlock,
                   tab == .login {
                    Button {
                        Task { await store.loginWithBiometrics() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: BiometricAuth.iconName)
                                .font(.body.weight(.semibold))
                            Text("Kirjaudu nopeasti (\(bioName))")
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(CaliTheme.gold)
                        .frame(maxWidth: 380)
                        .padding(.vertical, 13)
                        .background(CaliTheme.gold.opacity(0.14))
                        .clipShape(Capsule(style: .continuous))
                        .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: true), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 20)
            }
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
        }
        .background(CaliTheme.bg.ignoresSafeArea())
        .onAppear {
            tab = store.hasAnyAccounts ? .login : .register
            if identifier.isEmpty, let last = store.lastSignedInUsername {
                identifier = last
            }
            if store.canUseBiometricUnlock && !didAttemptAutoBiometric {
                didAttemptAutoBiometric = true
                Task { await store.loginWithBiometrics() }
            }
        }
    }

    private var loginForm: some View {
        VStack(spacing: 10) {
            TextField(L("Käyttäjätunnus tai sähköposti"), text: $identifier)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            SecureField(L("Salasana"), text: $password)
                .textContentType(.password)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { submitLogin() }
                .padding(13)
                .caliGlassTile(radius: 14)

            Button { submitLogin() } label: {
                Text(lang.t("Kirjaudu sisään"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.doneCircle.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
            }
            .disabled(identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
        }
    }

    private var registerForm: some View {
        VStack(spacing: 10) {
            TextField(L("Käyttäjätunnus"), text: $username)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            TextField(L("Sähköposti (valinnainen)"), text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            SecureField(L("Salasana (väh. 6 merkkiä)"), text: $password)
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .padding(13)
                .caliGlassTile(radius: 14)

            SecureField(L("Vahvista salasana"), text: $confirmPassword)
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .submitLabel(.go)
                .onSubmit { submitRegister() }
                .padding(13)
                .caliGlassTile(radius: 14)

            if let bioName = BiometricAuth.availableKindName {
                Toggle("Ota \(bioName) -pikakirjautuminen käyttöön", isOn: $enableBiometricsOnSignUp)
                    .font(.caption)
                    .foregroundStyle(CaliTheme.fg)
                    .tint(CaliTheme.gold)
                    .padding(.vertical, 2)
            }

            Button { submitRegister() } label: {
                Text(L("Luo tili ja kirjaudu"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.gold.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: true), lineWidth: 1.2))
            }
            .disabled(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.count < 6)
        }
    }

    private func submitLogin() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if store.login(identifier: identifier, password: password) {
            password = ""
        }
    }

    private func submitRegister() {
        guard password == confirmPassword else {
            store.authError = "Salasanat eivät täsmää."
            return
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let bio = BiometricAuth.availableKindName != nil && enableBiometricsOnSignUp
        if store.register(username: username, email: email, password: password, enableBiometric: bio) {
            password = ""
            confirmPassword = ""
        }
    }
}

// MARK: - Local Account Management Card (in Stats -> Settings)

struct LocalAccountCard: View {
    @EnvironmentObject var store: CaliStore
    @State private var showChangePassword = false
    @State private var showDeleteConfirm = false
    @State private var currentPw = ""
    @State private var newPw = ""
    @State private var confirmPw = ""
    @State private var deletePw = ""
    @State private var statusMsg = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L("TILI & KIRJAUTUMINEN"))
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(CaliTheme.fgDim)
                    if let user = store.currentUser {
                        Text(user.username)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(CaliTheme.fgStrong)
                        if !user.email.isEmpty {
                            Text(user.email)
                                .font(.caption2)
                                .foregroundStyle(CaliTheme.fgDim)
                        }
                    }
                }
                Spacer()
                Button(L("Kirjaudu ulos")) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    store.logout()
                }
                .buttonStyle(CaliPillButtonStyle())
            }

            if let bioName = BiometricAuth.availableKindName, let user = store.currentUser {
                Toggle("\(bioName) -pikakirjautuminen", isOn: Binding(
                    get: { user.biometricEnabled },
                    set: { store.setBiometricEnabled($0) }
                ))
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.fgStrong)
                .tint(CaliTheme.gold)
            }

            HStack(spacing: 8) {
                Button(L("Vaihda salasana")) {
                    statusMsg = ""
                    showChangePassword = true
                }
                .buttonStyle(CaliPillButtonStyle())

                Button(L("Poista tili")) {
                    statusMsg = ""
                    deletePw = ""
                    showDeleteConfirm = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.missCircle)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(CaliTheme.missCircle.opacity(0.14))
                .clipShape(Capsule())
                .buttonStyle(.plain)
            }

            if !statusMsg.isEmpty {
                Text(statusMsg)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(CaliTheme.doneCircle)
            }
        }
        .caliGlassCard()
        .sheet(isPresented: $showChangePassword) {
            NavigationStack {
                Form {
                    Section(L("Vaihda salasana")) {
                        SecureField(L("Nykyinen salasana"), text: $currentPw)
                        SecureField(L("Uusi salasana (väh. 6 merkkiä)"), text: $newPw)
                        SecureField(L("Vahvista uusi salasana"), text: $confirmPw)
                    }
                    if !store.authError.isEmpty {
                        Section {
                            Text(store.authError)
                                .font(.caption)
                                .foregroundStyle(CaliTheme.missCircle)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(CaliTheme.bg)
                .navigationTitle(L("Vaihda salasana"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(L("Peruuta")) { showChangePassword = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L("Tallenna")) {
                            guard newPw == confirmPw else {
                                store.authError = "Uudet salasanat eivät täsmää."
                                return
                            }
                            if store.changePassword(current: currentPw, new: newPw) {
                                currentPw = ""; newPw = ""; confirmPw = ""
                                statusMsg = "✓ Salasana päivitetty"
                                showChangePassword = false
                            }
                        }
                        .fontWeight(.bold)
                        .foregroundStyle(CaliTheme.gold)
                    }
                }
            }
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showDeleteConfirm) {
            NavigationStack {
                Form {
                    Section(L("Vahvista tilin poisto")) {
                        Text("Kaikki tämän tilin paikalliset treenit ja kuvat poistetaan pysyvästi laitteelta.")
                            .font(.caption)
                            .foregroundStyle(CaliTheme.fgDim)
                        SecureField(L("Syötä salasana vahvistukseksi"), text: $deletePw)
                    }
                    if !store.authError.isEmpty {
                        Section {
                            Text(store.authError)
                                .font(.caption)
                                .foregroundStyle(CaliTheme.missCircle)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(CaliTheme.bg)
                .navigationTitle(L("Poista tili"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(L("Peruuta")) { showDeleteConfirm = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L("Poista"), role: .destructive) {
                            if store.deleteCurrentAccount(password: deletePw) {
                                deletePw = ""
                                showDeleteConfirm = false
                            }
                        }
                        .fontWeight(.bold)
                        .foregroundStyle(CaliTheme.missCircle)
                    }
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
