import CommonCrypto
import Foundation
import LocalAuthentication
import Security
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Local Account Model & Secure Keychain + PBKDF2 Storage

struct LocalUserRecord: Codable, Identifiable, Equatable {
    let id: String
    var username: String
    var email: String
    var saltHex: String
    var hashHex: String
    var recoverySaltHex: String?
    var recoveryHashHex: String?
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

    static func generateRecoveryCode() -> String? {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var buf = [UInt8](repeating: 0, count: 8)
        guard SecRandomCopyBytes(kSecRandomDefault, buf.count, &buf) == errSecSuccess else { return nil }
        let chars = buf.map { alphabet[Int($0) % alphabet.count] }
        let p1 = String(chars[0..<4])
        let p2 = String(chars[4..<8])
        return "CALI-\(p1)-\(p2)"
    }

    static func normalizeRecoveryCode(_ raw: String) -> String {
        raw.uppercased().filter { $0.isLetter || $0.isNumber }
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

// MARK: - Biometric & Device Owner Auth Helper (Face ID / Touch ID / Device Passcode)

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
        ctx.localizedCancelTitle = L("Peruuta")
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return false
        }
        return (try? await ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)) ?? false
    }

    /// Authenticates device owner using Face ID, Touch ID, OR iPhone/iPad passcode (100% offline, zero PC needed).
    static func evaluateDeviceOwner(reason: String) async -> Bool {
        let ctx = LAContext()
        ctx.localizedCancelTitle = L("Peruuta")
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) else {
            return false
        }
        return (try? await ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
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
    @State private var showPassword = false
    @State private var enableBiometricsOnSignUp = true
    @State private var didAttemptAutoBiometric = false
    @State private var showForgotSheet = false
    @State private var showRestoreImporter = false
    @State private var restoreBanner = ""
    @State private var showLanguageSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showLanguageSheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Text(lang.current.flag).font(.caption)
                            Text(lang.current.shortCode).font(.caption2.weight(.bold)).foregroundStyle(CaliTheme.fgStrong)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(CaliTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(CaliTheme.glassRim(accent: CaliTheme.todayBlue, strong: false), lineWidth: 0.9))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                Image("pose-hero")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 118)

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

                        if !store.hasAnyAccounts && tab == .login {
                            Button(L("Luo tili")) {
                                withAnimation { tab = .register }
                                store.authError = ""
                            }
                            .buttonStyle(CaliPillButtonStyle(primary: true))
                        }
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
                            Text("\(L("Kirjaudu")) (\(bioName))")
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

                Button {
                    showRestoreImporter = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.down.doc.fill")
                            .font(.caption.weight(.semibold))
                        Text(lang.t("Palauta tiedot varmuuskopiosta (.json)"))
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(CaliTheme.fgStrong)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(CaliTheme.card2)
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.border, lineWidth: 0.9))
                }
                .buttonStyle(.plain)

                if !restoreBanner.isEmpty {
                    Text(restoreBanner)
                        .font(.caption)
                        .foregroundStyle(CaliTheme.doneCircle)
                        .multilineTextAlignment(.center)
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
            if store.suppressAutoBiometricOnce {
                store.suppressAutoBiometricOnce = false
                didAttemptAutoBiometric = true
            } else if store.canUseBiometricUnlock && !didAttemptAutoBiometric {
                didAttemptAutoBiometric = true
                Task { await store.loginWithBiometrics() }
            }
        }
        .fileImporter(isPresented: $showRestoreImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    if let err = store.importBackupJSON(data) {
                        store.authError = err
                    } else {
                        restoreBanner = lang.t("Tiedot palautettu varmuuskopiosta ✓")
                    }
                } else {
                    store.authError = lang.t("Varmuuskopiotiedosto (.json) ei kelpaa.")
                }
            case .failure:
                break
            }
        }
        .sheet(isPresented: $showForgotSheet) {
            LocalForgotPasswordSheet(prefillIdentifier: identifier)
                .environmentObject(store)
        }
        .sheet(isPresented: $showLanguageSheet) {
            LanguagePickerSheet()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var loginForm: some View {
        VStack(spacing: 10) {
            TextField("", text: $identifier, prompt: Text(L("Käyttäjätunnus tai sähköposti")).foregroundColor(CaliTheme.fgDim))
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)
                .padding(13)
                .caliGlassTile(radius: 14)

            HStack(spacing: 8) {
                Group {
                    if showPassword {
                        TextField("", text: $password, prompt: Text(L("Salasana")).foregroundColor(CaliTheme.fgDim))
                    } else {
                        SecureField("", text: $password, prompt: Text(L("Salasana")).foregroundColor(CaliTheme.fgDim))
                    }
                }
                .textContentType(.password)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)
                .submitLabel(.go)
                .onSubmit { submitLogin() }

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgDim)
                }
                .buttonStyle(.plain)
            }
            .padding(13)
            .caliGlassTile(radius: 14)

            Button { submitLogin() } label: {
                Text(L("Kirjaudu sisään"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CaliTheme.fgStrong)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(CaliTheme.doneCircle.opacity(0.24))
                    .clipShape(Capsule(style: .continuous))
                    .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
            }
            .disabled(identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)

            HStack {
                Button(L("Unohtuiko salasana?")) {
                    store.authError = ""
                    showForgotSheet = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.todayBlue)
                Spacer()
            }
            .padding(.top, 2)
        }
    }

    private var registerForm: some View {
        VStack(spacing: 10) {
            TextField("", text: $username, prompt: Text(L("Käyttäjätunnus")).foregroundColor(CaliTheme.fgDim))
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)
                .padding(13)
                .caliGlassTile(radius: 14)

            TextField("", text: $email, prompt: Text(L("Sähköposti (valinnainen)")).foregroundColor(CaliTheme.fgDim))
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)
                .padding(13)
                .caliGlassTile(radius: 14)

            HStack(spacing: 8) {
                Group {
                    if showPassword {
                        TextField("", text: $password, prompt: Text(L("Salasana (väh. 6 merkkiä)")).foregroundColor(CaliTheme.fgDim))
                    } else {
                        SecureField("", text: $password, prompt: Text(L("Salasana (väh. 6 merkkiä)")).foregroundColor(CaliTheme.fgDim))
                    }
                }
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CaliTheme.fgDim)
                }
                .buttonStyle(.plain)
            }
            .padding(13)
            .caliGlassTile(radius: 14)

            SecureField("", text: $confirmPassword, prompt: Text(L("Vahvista salasana")).foregroundColor(CaliTheme.fgDim))
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .foregroundStyle(CaliTheme.fgStrong)
                .submitLabel(.go)
                .onSubmit { submitRegister() }
                .padding(13)
                .caliGlassTile(radius: 14)

            if let bioName = BiometricAuth.availableKindName {
                Toggle("\(bioName)", isOn: $enableBiometricsOnSignUp)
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
            store.authError = L("Salasanat eivät täsmää.")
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

// MARK: - Local Forgot Password Sheet (100% Offline: Face ID / Passcode OR Recovery Code!)

struct LocalForgotPasswordSheet: View {
    @EnvironmentObject var store: CaliStore
    @ObservedObject private var lang = LanguageManager.shared
    @Environment(\.dismiss) private var dismiss

    var prefillIdentifier: String = ""

    @State private var identifier = ""
    @State private var recoveryCode = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showNewPassword = false
    @State private var verifiedByDevice = false
    @State private var deviceAccounts: [String] = []
    @State private var useCodeMode = false
    @State private var statusMsg = ""
    @State private var isError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(L("Palauta salasana ilman PC-palvelinta laitteen Face ID:llä / pääsykoodilla tai sähköpostiisi tallennetulla palautuskoodilla."))
                        .font(.caption)
                        .foregroundStyle(CaliTheme.fgDim)

                    if !verifiedByDevice {
                        TextField("", text: $identifier, prompt: Text(L("Käyttäjätunnus tai sähköposti")).foregroundColor(CaliTheme.fgDim))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .foregroundStyle(CaliTheme.fgStrong)
                            .padding(12)
                            .caliGlassTile(radius: 12)
                    }

                    if !verifiedByDevice && !useCodeMode {
                        Button {
                            Task { await verifyWithDevice() }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: BiometricAuth.iconName)
                                Text(L("Palauta Face ID:llä / pääsykoodilla"))
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CaliTheme.gold.opacity(0.22))
                            .clipShape(Capsule(style: .continuous))
                            .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: true), lineWidth: 1.1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation { useCodeMode = true }
                            statusMsg = ""
                        } label: {
                            Text(L("Minulla on palautuskoodi (CALI-XXXX-XXXX)"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(CaliTheme.todayBlue)
                        }
                        .buttonStyle(.plain)
                    }

                    if verifiedByDevice {
                        if deviceAccounts.count > 1 {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(L("Valitse tili tältä laitteelta"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(CaliTheme.fgDim)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(deviceAccounts, id: \.self) { uname in
                                            let selected = identifier.lowercased() == uname.lowercased()
                                            Button {
                                                identifier = uname
                                                statusMsg = ""
                                            } label: {
                                                Text(uname)
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(selected ? CaliTheme.fgStrong : CaliTheme.fg)
                                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                                    .background(selected ? CaliTheme.gold.opacity(0.22) : CaliTheme.card2)
                                                    .clipShape(Capsule())
                                                    .overlay(Capsule().strokeBorder(selected ? CaliTheme.gold : CaliTheme.border, lineWidth: 1))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        } else if !identifier.isEmpty {
                            HStack(spacing: 8) {
                                Image(systemName: "person.crop.circle.badge.checkmark")
                                    .foregroundStyle(CaliTheme.doneCircle)
                                Text(identifier)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(CaliTheme.fgStrong)
                            }
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .caliGlassTile(radius: 10)
                        }

                        // Instant 1-tap sign-in right after Face ID / device passcode!
                        Button {
                            if store.signInAfterDeviceAuth(identifier: identifier) {
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                                dismiss()
                            } else {
                                statusMsg = store.authError.isEmpty ? L("Tiliä ei löytynyt tältä laitteelta.") : store.authError
                                isError = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "lock.open.fill")
                                Text(L("Kirjaudu suoraan sisään"))
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(CaliTheme.fgStrong)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(CaliTheme.doneCircle.opacity(0.28))
                            .clipShape(Capsule(style: .continuous))
                            .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.doneCircle, strong: true), lineWidth: 1.2))
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(CaliTheme.border).padding(.vertical, 4)

                        Text(L("Tai aseta uusi salasana:"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CaliTheme.fgDim)
                    }

                    if useCodeMode && !verifiedByDevice {
                        TextField("", text: $recoveryCode, prompt: Text("CALI-XXXX-XXXX").foregroundColor(CaliTheme.fgDim))
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .foregroundStyle(CaliTheme.fgStrong)
                            .padding(12)
                            .caliGlassTile(radius: 12)
                    }

                    if verifiedByDevice || useCodeMode {
                        HStack(spacing: 8) {
                            Group {
                                if showNewPassword {
                                    TextField("", text: $newPassword, prompt: Text(L("Uusi salasana (väh. 6 merkkiä)")).foregroundColor(CaliTheme.fgDim))
                                } else {
                                    SecureField("", text: $newPassword, prompt: Text(L("Uusi salasana (väh. 6 merkkiä)")).foregroundColor(CaliTheme.fgDim))
                                }
                            }
                            .textContentType(.oneTimeCode)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .foregroundStyle(CaliTheme.fgStrong)

                            Button {
                                showNewPassword.toggle()
                            } label: {
                                Image(systemName: showNewPassword ? "eye.slash" : "eye")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CaliTheme.fgDim)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .caliGlassTile(radius: 12)

                        Group {
                            if showNewPassword {
                                TextField("", text: $confirmPassword, prompt: Text(L("Vahvista uusi salasana")).foregroundColor(CaliTheme.fgDim))
                            } else {
                                SecureField("", text: $confirmPassword, prompt: Text(L("Vahvista uusi salasana")).foregroundColor(CaliTheme.fgDim))
                            }
                        }
                        .textContentType(.oneTimeCode)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .foregroundStyle(CaliTheme.fgStrong)
                        .padding(12)
                        .caliGlassTile(radius: 12)

                        Button {
                            submitReset()
                        } label: {
                            Text(L("Vaihda salasana ja kirjaudu"))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(CaliTheme.fgStrong)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CaliTheme.gold.opacity(0.22))
                                .clipShape(Capsule(style: .continuous))
                                .overlay(Capsule(style: .continuous).strokeBorder(CaliTheme.glassRim(accent: CaliTheme.gold, strong: true), lineWidth: 1.1))
                        }
                        .buttonStyle(.plain)
                    }

                    if !statusMsg.isEmpty {
                        Text(statusMsg)
                            .font(.caption)
                            .foregroundStyle(isError ? CaliTheme.missCircle : CaliTheme.doneCircle)
                    }
                }
                .padding(16)
            }
            .background(CaliTheme.bg)
            .navigationTitle(L("Salasanan palautus"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Sulje")) { dismiss() }
                }
            }
            .onAppear {
                if identifier.isEmpty {
                    identifier = prefillIdentifier.isEmpty ? (store.lastSignedInUsername ?? "") : prefillIdentifier
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func verifyWithDevice() async {
        statusMsg = ""
        isError = false
        let accounts = store.localAccountUsernames()
        guard !accounts.isEmpty else {
            statusMsg = L("Tällä laitteella ei ole vielä tiliä — valitse 'Luo tili'.")
            isError = true
            return
        }
        let ok = await BiometricAuth.evaluateDeviceOwner(reason: L("Vahvista henkilöllisyytesi salasanan palauttamiseksi"))
        if ok {
            deviceAccounts = accounts
            if !store.accountExists(identifier: identifier) {
                identifier = accounts[0]
            }
            verifiedByDevice = true
            statusMsg = L("Vahvistettu ✓ Aseta uusi salasana.")
            isError = false
        } else {
            statusMsg = L("Laitteen vahvistus peruutettiin.")
            isError = true
        }
    }

    private func submitReset() {
        statusMsg = ""
        isError = false
        guard newPassword.count >= 6 else {
            statusMsg = L("Salasanan tulee olla vähintään 6 merkkiä.")
            isError = true
            return
        }
        guard newPassword == confirmPassword else {
            statusMsg = L("Salasanat eivät täsmää.")
            isError = true
            return
        }
        let ok: Bool
        if verifiedByDevice {
            ok = store.resetPasswordAfterDeviceAuth(identifier: identifier, newPassword: newPassword)
        } else {
            ok = store.resetPasswordWithRecoveryCode(identifier: identifier, code: recoveryCode, newPassword: newPassword)
        }
        if ok {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        } else {
            statusMsg = store.authError.isEmpty ? L("Palautus epäonnistui.") : store.authError
            isError = true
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
    @State private var generatedRecoveryCode: String? = nil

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
                Toggle("\(bioName)", isOn: Binding(
                    get: { user.biometricEnabled },
                    set: { store.setBiometricEnabled($0) }
                ))
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.fgStrong)
                .tint(CaliTheme.gold)
            }

            // Recovery Code (for Email / Backup without PC!)
            if let code = generatedRecoveryCode ?? store.latestRecoveryCode {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("PALAUTUSKOODI (TALLENNA SÄHKÖPOSTIIN)"))
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(CaliTheme.gold)
                    HStack {
                        Text(code)
                            .font(.subheadline.weight(.bold).monospaced())
                            .foregroundStyle(CaliTheme.fgStrong)
                        Spacer()
                        Button {
                            UIPasteboard.general.string = code
                            statusMsg = L("Palautuskoodi kopioitu ✓")
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                        }
                        .buttonStyle(CaliPillButtonStyle())

                        if let mailURL = emailBackupURL(code: code) {
                            Link(destination: mailURL) {
                                Label(L("Sähköpostiin"), systemImage: "envelope")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(CaliTheme.gold)
                                    .padding(.horizontal, 9).padding(.vertical, 5)
                                    .background(CaliTheme.gold.opacity(0.16))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(10)
                .background(CaliTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CaliTheme.gold.opacity(0.45), lineWidth: 0.9))
            }

            HStack(spacing: 8) {
                Button(L("Vaihda salasana")) {
                    statusMsg = ""
                    showChangePassword = true
                }
                .buttonStyle(CaliPillButtonStyle())

                Button(L("Luo palautuskoodi")) {
                    if let code = store.regenerateRecoveryCode() {
                        generatedRecoveryCode = code
                        statusMsg = L("Uusi palautuskoodi luotu ✓")
                    }
                }
                .buttonStyle(CaliPillButtonStyle())

                Button(L("Poista tili")) {
                    statusMsg = ""
                    deletePw = ""
                    showDeleteConfirm = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(CaliTheme.missCircle)
                .padding(.horizontal, 10).padding(.vertical, 7)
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
                                store.authError = L("Salasanat eivät täsmää.")
                                return
                            }
                            if store.changePassword(current: currentPw, new: newPw) {
                                currentPw = ""; newPw = ""; confirmPw = ""
                                statusMsg = L("Tallennettu ✓")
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
                        Text(L("Kaikki treenimerkinnät, taidot, painotiedot ja kuvat poistetaan pysyvästi eikä niitä voi palauttaa."))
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

    private func emailBackupURL(code: String) -> URL? {
        let to = store.currentUser?.email ?? ""
        let user = store.currentUser?.username ?? "CALI"
        let subject = "CALI Palautuskoodi (\(user))"
        let body = "CALI-tilin palautuskoodi (\(user)): \(code)\n\nSäilytä tämä koodi tallessa salasanan palautusta varten."
        var comps = URLComponents()
        comps.scheme = "mailto"
        comps.path = to
        comps.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body)
        ]
        return comps.url
    }
}
