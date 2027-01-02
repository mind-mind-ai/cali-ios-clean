import Foundation
import Security
import SwiftUI
import UIKit
import WidgetKit

@MainActor
final class CaliStore: ObservableObject {
    @Published var state: CaliState = CaliState.freshDefault()
    @Published var isAuthenticated: Bool = false
    var suppressAutoBiometricOnce: Bool = false
    @Published var currentUser: LocalUserRecord? = nil
    @Published var authError: String = ""
    @Published var hasAnyAccounts: Bool = false
    @Published var lastSignedInUsername: String? = nil
    @Published var latestRecoveryCode: String? = nil

    private let photoMemCache = NSCache<NSString, UIImage>()
    private let maxPhotoBytes = 1_536_000
    private let maxPhotosCount = 300
    private var failedLoginAttempts = 0
    private var lockoutUntil: Date? = nil

    init() {
        self.photoMemCache.countLimit = 80
        bootstrapAuth()
    }

    var canUseBiometricUnlock: Bool {
        guard BiometricAuth.availableKindName != nil else { return false }
        let vault = LocalAuthKeychain.loadVault()
        let targetId = vault.activeUserId ?? vault.lastUserId
        guard let uid = targetId,
              let user = vault.users.first(where: { $0.id == uid }) else {
            return false
        }
        return user.biometricEnabled
    }

    private var appSupportDir: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var legacyStateURL: URL {
        appSupportDir.appendingPathComponent("cali-state.json")
    }

    private var legacyPhotosDir: URL {
        appSupportDir.appendingPathComponent("cali-photos", isDirectory: true)
    }

    private func userDir(for userId: String) -> URL {
        let dir = appSupportDir
            .appendingPathComponent("users", isDirectory: true)
            .appendingPathComponent(userId, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var localStateURL: URL {
        if let uid = currentUser?.id {
            return userDir(for: uid).appendingPathComponent("cali-state.json")
        }
        return legacyStateURL
    }

    private var photosDir: URL {
        let base = currentUser.map { userDir(for: $0.id) } ?? appSupportDir
        let dir = base.appendingPathComponent("cali-photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Local Authentication

    private func bootstrapAuth() {
        let vault = LocalAuthKeychain.loadVault()
        hasAnyAccounts = !vault.users.isEmpty
        if let lastId = vault.lastUserId ?? vault.activeUserId,
           let lastUser = vault.users.first(where: { $0.id == lastId }) {
            lastSignedInUsername = lastUser.username
        }

        if let activeId = vault.activeUserId,
           let user = vault.users.first(where: { $0.id == activeId }) {
            if user.biometricEnabled && BiometricAuth.availableKindName != nil {
                // Require Face ID / Touch ID or password on launch when biometric lock is active
                currentUser = nil
                isAuthenticated = false
            } else {
                completeSignIn(user: user)
            }
        } else {
            currentUser = nil
            isAuthenticated = false
        }
    }

    private func completeSignIn(user: LocalUserRecord) {
        currentUser = user
        isAuthenticated = true
        authError = ""
        lastSignedInUsername = user.username
        photoMemCache.removeAllObjects()
        loadLocalState()
        let snapshot = state
        Task {
            await NotificationManager.shared.rescheduleAll(for: snapshot)
        }
    }

    func register(username: String, email: String, password: String, enableBiometric: Bool) -> Bool {
        authError = ""
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        guard cleanUser.count >= 2, cleanUser.count <= 32 else {
            authError = "Käyttäjätunnuksen pituuden tulee olla 2–32 merkkiä."
            return false
        }
        guard password.count >= 6 else {
            authError = "Salasanan tulee olla vähintään 6 merkkiä."
            return false
        }

        var vault = LocalAuthKeychain.loadVault()
        let lowerUser = cleanUser.lowercased()
        if vault.users.contains(where: { $0.username.lowercased() == lowerUser }) {
            authError = "Käyttäjätunnus on jo käytössä tällä laitteella."
            return false
        }
        if !cleanEmail.isEmpty && vault.users.contains(where: { !$0.email.isEmpty && $0.email.lowercased() == cleanEmail }) {
            authError = "Sähköposti on jo rekisteröity tällä laitteella."
            return false
        }

        guard let userId = LocalAuthCrypto.randomHex(bytes: 16),
              let salt = LocalAuthCrypto.randomHex(bytes: 16),
              let hash = LocalAuthCrypto.deriveHashHex(password: password, saltHex: salt),
              let recCode = LocalAuthCrypto.generateRecoveryCode(),
              let recSalt = LocalAuthCrypto.randomHex(bytes: 16),
              let recHash = LocalAuthCrypto.deriveHashHex(password: LocalAuthCrypto.normalizeRecoveryCode(recCode), saltHex: recSalt) else {
            authError = L("Salasanan suojaaminen epäonnistui.")
            return false
        }

        let isFirstAccount = vault.users.isEmpty
        let record = LocalUserRecord(
            id: userId,
            username: cleanUser,
            email: cleanEmail,
            saltHex: salt,
            hashHex: hash,
            recoverySaltHex: recSalt,
            recoveryHashHex: recHash,
            biometricEnabled: enableBiometric,
            createdAt: Int64(Date().timeIntervalSince1970 * 1000)
        )
        latestRecoveryCode = recCode

        // Preserve any pre-existing standalone data for the very first account created!
        if isFirstAccount {
            let destDir = userDir(for: userId)
            let fm = FileManager.default
            if fm.fileExists(atPath: legacyStateURL.path) {
                let destState = destDir.appendingPathComponent("cali-state.json")
                if !fm.fileExists(atPath: destState.path) {
                    try? fm.copyItem(at: legacyStateURL, to: destState)
                }
            }
            if fm.fileExists(atPath: legacyPhotosDir.path) {
                let destPhotos = destDir.appendingPathComponent("cali-photos", isDirectory: true)
                if !fm.fileExists(atPath: destPhotos.path) {
                    try? fm.copyItem(at: legacyPhotosDir, to: destPhotos)
                }
            }
        }

        vault.users.append(record)
        vault.activeUserId = userId
        vault.lastUserId = userId
        guard LocalAuthKeychain.saveVault(vault) else {
            authError = "Tilin tallennus Keychainiin epäonnistui."
            return false
        }

        hasAnyAccounts = true
        completeSignIn(user: record)
        return true
    }

    func login(identifier: String, password: String) -> Bool {
        authError = ""
        if let until = lockoutUntil, Date() < until {
            let left = max(1, Int(ceil(until.timeIntervalSinceNow)))
            authError = "Liian monta yritystä. Odota \(left) s."
            return false
        }

        let needle = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var vault = LocalAuthKeychain.loadVault()
        if vault.users.isEmpty {
            hasAnyAccounts = false
            authError = L("Tällä laitteella ei ole vielä tiliä — valitse 'Luo tili'.")
            return false
        }
        guard let user = vault.users.first(where: {
            $0.username.lowercased() == needle || (!$0.email.isEmpty && $0.email.lowercased() == needle)
        }) else {
            registerFailedAttempt()
            authError = L("Virheellinen käyttäjätunnus tai salasana.")
            return false
        }

        guard let derived = LocalAuthCrypto.deriveHashHex(password: password, saltHex: user.saltHex),
              LocalAuthCrypto.constantTimeEquals(derived, user.hashHex) else {
            registerFailedAttempt()
            authError = L("Virheellinen käyttäjätunnus tai salasana.")
            return false
        }

        failedLoginAttempts = 0
        lockoutUntil = nil
        vault.activeUserId = user.id
        vault.lastUserId = user.id
        _ = LocalAuthKeychain.saveVault(vault)
        completeSignIn(user: user)
        return true
    }

    func loginWithBiometrics() async {
        authError = ""
        var vault = LocalAuthKeychain.loadVault()
        let targetId = vault.activeUserId ?? vault.lastUserId
        guard let uid = targetId,
              let user = vault.users.first(where: { $0.id == uid }),
              user.biometricEnabled else {
            return
        }

        let ok = await BiometricAuth.evaluate(reason: "Avaa CALI-tilisi (\(user.username))")
        if ok {
            vault.activeUserId = user.id
            vault.lastUserId = user.id
            _ = LocalAuthKeychain.saveVault(vault)
            completeSignIn(user: user)
        }
    }

    func logout() {
        var vault = LocalAuthKeychain.loadVault()
        if let uid = currentUser?.id {
            vault.lastUserId = uid
        }
        vault.activeUserId = nil
        _ = LocalAuthKeychain.saveVault(vault)

        photoMemCache.removeAllObjects()
        currentUser = nil
        suppressAutoBiometricOnce = true
        isAuthenticated = false
        authError = ""
        state = CaliState.freshDefault()
    }

    func setBiometricEnabled(_ enabled: Bool) {
        guard var user = currentUser else { return }
        var vault = LocalAuthKeychain.loadVault()
        guard let idx = vault.users.firstIndex(where: { $0.id == user.id }) else { return }
        user.biometricEnabled = enabled
        vault.users[idx] = user
        if LocalAuthKeychain.saveVault(vault) {
            currentUser = user
        }
    }

    func changePassword(current: String, new: String) -> Bool {
        authError = ""
        guard var user = currentUser else { return false }
        guard new.count >= 6 else {
            authError = "Uuden salasanan tulee olla vähintään 6 merkkiä."
            return false
        }
        guard let curDerived = LocalAuthCrypto.deriveHashHex(password: current, saltHex: user.saltHex),
              LocalAuthCrypto.constantTimeEquals(curDerived, user.hashHex) else {
            authError = "Nykyinen salasana on väärä."
            return false
        }
        guard let newSalt = LocalAuthCrypto.randomHex(bytes: 16),
              let newHash = LocalAuthCrypto.deriveHashHex(password: new, saltHex: newSalt) else {
            authError = "Salasanan vaihto epäonnistui."
            return false
        }
        var vault = LocalAuthKeychain.loadVault()
        guard let idx = vault.users.firstIndex(where: { $0.id == user.id }) else { return false }
        user.saltHex = newSalt
        user.hashHex = newHash
        vault.users[idx] = user
        guard LocalAuthKeychain.saveVault(vault) else {
            authError = "Tallennus Keychainiin epäonnistui."
            return false
        }
        currentUser = user
        return true
    }

    func accountExists(identifier: String) -> Bool {
        let needle = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let vault = LocalAuthKeychain.loadVault()
        return vault.users.contains {
            $0.username.lowercased() == needle || (!$0.email.isEmpty && $0.email.lowercased() == needle)
        }
    }

    func localAccountUsernames() -> [String] {
        LocalAuthKeychain.loadVault().users.map(\.username)
    }

    func signInAfterDeviceAuth(identifier: String) -> Bool {
        authError = ""
        let needle = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var vault = LocalAuthKeychain.loadVault()
        let idx: Int?
        if needle.isEmpty {
            idx = vault.users.count == 1 ? 0 : nil
        } else {
            idx = vault.users.firstIndex(where: {
                $0.username.lowercased() == needle || (!$0.email.isEmpty && $0.email.lowercased() == needle)
            })
        }
        guard let targetIdx = idx else {
            authError = L("Tiliä ei löytynyt tältä laitteelta.")
            return false
        }
        vault.activeUserId = vault.users[targetIdx].id
        vault.lastUserId = vault.users[targetIdx].id
        guard LocalAuthKeychain.saveVault(vault) else {
            authError = L("Tallennus Keychainiin epäonnistui.")
            return false
        }
        failedLoginAttempts = 0
        lockoutUntil = nil
        completeSignIn(user: vault.users[targetIdx])
        return true
    }

    func resetPasswordAfterDeviceAuth(identifier: String, newPassword: String) -> Bool {
        authError = ""
        guard newPassword.count >= 6 else {
            authError = L("Salasanan tulee olla vähintään 6 merkkiä.")
            return false
        }
        let needle = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var vault = LocalAuthKeychain.loadVault()
        guard let idx = vault.users.firstIndex(where: {
            $0.username.lowercased() == needle || (!$0.email.isEmpty && $0.email.lowercased() == needle)
        }) else {
            authError = L("Tiliä ei löytynyt tältä laitteelta.")
            return false
        }
        guard let newSalt = LocalAuthCrypto.randomHex(bytes: 16),
              let newHash = LocalAuthCrypto.deriveHashHex(password: newPassword, saltHex: newSalt) else {
            authError = L("Palautus epäonnistui.")
            return false
        }
        vault.users[idx].saltHex = newSalt
        vault.users[idx].hashHex = newHash
        vault.activeUserId = vault.users[idx].id
        vault.lastUserId = vault.users[idx].id
        guard LocalAuthKeychain.saveVault(vault) else {
            authError = L("Tallennus Keychainiin epäonnistui.")
            return false
        }
        failedLoginAttempts = 0
        lockoutUntil = nil
        completeSignIn(user: vault.users[idx])
        return true
    }

    func resetPasswordWithRecoveryCode(identifier: String, code: String, newPassword: String) -> Bool {
        authError = ""
        guard newPassword.count >= 6 else {
            authError = L("Salasanan tulee olla vähintään 6 merkkiä.")
            return false
        }
        let needle = identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normCode = LocalAuthCrypto.normalizeRecoveryCode(code)
        var vault = LocalAuthKeychain.loadVault()
        guard let idx = vault.users.firstIndex(where: {
            $0.username.lowercased() == needle || (!$0.email.isEmpty && $0.email.lowercased() == needle)
        }) else {
            authError = L("Tiliä ei löytynyt tältä laitteelta.")
            return false
        }
        let user = vault.users[idx]
        guard let rSalt = user.recoverySaltHex,
              let rHash = user.recoveryHashHex,
              let derivedCode = LocalAuthCrypto.deriveHashHex(password: normCode, saltHex: rSalt),
              LocalAuthCrypto.constantTimeEquals(derivedCode, rHash) else {
            authError = L("Virheellinen palautuskoodi.")
            return false
        }
        return resetPasswordAfterDeviceAuth(identifier: identifier, newPassword: newPassword)
    }

    func regenerateRecoveryCode() -> String? {
        guard var user = currentUser,
              let recCode = LocalAuthCrypto.generateRecoveryCode(),
              let recSalt = LocalAuthCrypto.randomHex(bytes: 16),
              let recHash = LocalAuthCrypto.deriveHashHex(password: LocalAuthCrypto.normalizeRecoveryCode(recCode), saltHex: recSalt) else {
            return nil
        }
        var vault = LocalAuthKeychain.loadVault()
        guard let idx = vault.users.firstIndex(where: { $0.id == user.id }) else { return nil }
        user.recoverySaltHex = recSalt
        user.recoveryHashHex = recHash
        vault.users[idx] = user
        guard LocalAuthKeychain.saveVault(vault) else { return nil }
        currentUser = user
        latestRecoveryCode = recCode
        return recCode
    }

    func deleteCurrentAccount(password: String) -> Bool {
        authError = ""
        guard let user = currentUser else { return false }
        guard let derived = LocalAuthCrypto.deriveHashHex(password: password, saltHex: user.saltHex),
              LocalAuthCrypto.constantTimeEquals(derived, user.hashHex) else {
            authError = "Salasana on väärä."
            return false
        }
        let dir = userDir(for: user.id)
        try? FileManager.default.removeItem(at: dir)
        var vault = LocalAuthKeychain.loadVault()
        vault.users.removeAll { $0.id == user.id }
        vault.activeUserId = nil
        if vault.lastUserId == user.id {
            vault.lastUserId = vault.users.first?.id
        }
        _ = LocalAuthKeychain.saveVault(vault)
        hasAnyAccounts = !vault.users.isEmpty
        lastSignedInUsername = vault.users.first?.username
        photoMemCache.removeAllObjects()
        currentUser = nil
        suppressAutoBiometricOnce = true
        isAuthenticated = false
        state = CaliState.freshDefault()
        if let defaults = UserDefaults(suiteName: CaliConstants.appGroupID) {
            defaults.removeObject(forKey: CaliConstants.sharedStateKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }

    private func registerFailedAttempt() {
        failedLoginAttempts += 1
        if failedLoginAttempts >= 5 {
            lockoutUntil = Date().addingTimeInterval(30)
            failedLoginAttempts = 0
        }
    }

    // MARK: - Local State Persistence

    private func loadLocalState() {
        if let data = try? Data(contentsOf: localStateURL),
           var decoded = try? JSONDecoder().decode(CaliState.self, from: data) {
            // Strip legacy built-in meal/start defaults in CALI Clean while preserving user edits
            var cleaned = false
            if let meals = decoded.customPlan?.meals,
               !meals.isEmpty,
               meals.allSatisfy({ ["morning", "warm", "evening"].contains($0.id) && ($0.desc.contains("🥛") || $0.desc.contains("🍚") || $0.desc.contains("🍞")) }) {
                decoded.customPlan?.meals = nil
                cleaned = true
            }
            if let tips = decoded.customPlan?.tips,
               !tips.isEmpty,
               tips.allSatisfy({ $0.hasPrefix("🥩") || $0.hasPrefix("💧") || $0.hasPrefix("⏱️") || $0.hasPrefix("😴") }) {
                decoded.customPlan?.tips = nil
                cleaned = true
            }
            if decoded.settings.startNote.contains("🎂") {
                decoded.settings.startNote = ""
                cleaned = true
            }
            state = decoded
            if cleaned {
                persistLocalState()
            } else {
                syncWidgetSharedState(data: data)
            }
        } else {
            state = CaliState.freshDefault()
            persistLocalState()
        }
    }

    private func persistLocalState() {
        guard isAuthenticated, let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: localStateURL, options: [.atomic, .completeFileProtection])
        syncWidgetSharedState(data: data)
    }

    private func syncWidgetSharedState(data: Data) {
        if let defaults = UserDefaults(suiteName: CaliConstants.appGroupID),
           let str = String(data: data, encoding: .utf8) {
            defaults.set(str, forKey: CaliConstants.sharedStateKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func mutate(_ block: (inout CaliState) -> Void) {
        block(&state)
        if state.customPlan?.isEmpty == true {
            state.customPlan = nil
        }
        state.updatedAt = Int64(Date().timeIntervalSince1970 * 1000)
        persistLocalState()
        let snapshot = state
        Task { await NotificationManager.shared.rescheduleAll(for: snapshot) }
    }

    func resetAllData() {
        try? FileManager.default.removeItem(at: localStateURL)
        try? FileManager.default.removeItem(at: photosDir)
        photoMemCache.removeAllObjects()
        if let defaults = UserDefaults(suiteName: CaliConstants.appGroupID) {
            defaults.removeObject(forKey: CaliConstants.sharedStateKey)
        }
        state = CaliState.freshDefault()
        persistLocalState()
        let snapshot = state
        Task { await NotificationManager.shared.rescheduleAll(for: snapshot) }
    }

    // MARK: - Backup Export / Import

    func exportBackupJSON() -> Data? {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? enc.encode(state)
    }

    func importBackupJSON(_ data: Data) -> String? {
        guard data.count <= 2 * 1024 * 1024 else {
            return "Tiedosto on liian suuri (max 2 MB)."
        }
        guard let rawObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              rawObj["days"] is [String: Any],
              rawObj["skills"] is [Any],
              let decoded = try? JSONDecoder().decode(CaliState.self, from: data) else {
            return "Tiedosto ei ole kelvollinen CALI-varmuuskopio."
        }
        mutate { s in
            s = decoded
        }
        return nil
    }

    // MARK: - Local Photos

    private func isValidPhotoID(_ id: String) -> Bool {
        id.count == 32 && id.allSatisfy { ("0"..."9").contains($0) || ("a"..."f").contains($0) }
    }

    private func generatePhotoID() -> String? {
        var bytes = [UInt8](repeating: 0, count: 16)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        guard status == errSecSuccess else { return nil }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    func savePhoto(jpegData: Data, tag: String, note: String) -> Bool {
        guard !jpegData.isEmpty,
              jpegData.count <= maxPhotoBytes,
              state.photos.count < maxPhotosCount,
              let id = generatePhotoID(),
              let img = UIImage(data: jpegData) else {
            return false
        }
        let targetURL = photosDir.appendingPathComponent("\(id).jpg")
        do {
            try jpegData.write(to: targetURL, options: [.atomic, .completeFileProtection])
            photoMemCache.setObject(img, forKey: id as NSString)
            mutate { st in
                st.photos.insert(PhotoEntry(id: id, date: CaliDate.iso(Date()), tag: tag, note: note), at: 0)
            }
            return true
        } catch {
            return false
        }
    }

    func loadPhotoImage(id: String) -> UIImage? {
        guard isValidPhotoID(id) else { return nil }
        if let cached = photoMemCache.object(forKey: id as NSString) {
            return cached
        }
        let diskURL = photosDir.appendingPathComponent("\(id).jpg")
        if let data = try? Data(contentsOf: diskURL), let img = UIImage(data: data) {
            photoMemCache.setObject(img, forKey: id as NSString)
            return img
        }
        return nil
    }

    func deletePhoto(id: String) {
        guard isValidPhotoID(id) else { return }
        photoMemCache.removeObject(forKey: id as NSString)
        let diskURL = photosDir.appendingPathComponent("\(id).jpg")
        try? FileManager.default.removeItem(at: diskURL)
        mutate { st in
            st.photos.removeAll { $0.id == id }
        }
    }
}
