import Foundation
import Security
import SwiftUI
import UIKit
import WidgetKit

@MainActor
final class CaliStore: ObservableObject {
    @Published var state: CaliState = CaliState.freshDefault()

    private let photoMemCache = NSCache<NSString, UIImage>()
    private let maxPhotoBytes = 1_536_000
    private let maxPhotosCount = 300

    init() {
        self.photoMemCache.countLimit = 80
        loadLocalState()
        Task {
            await NotificationManager.shared.rescheduleAll(for: state)
        }
    }

    private var appSupportDir: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var localStateURL: URL {
        appSupportDir.appendingPathComponent("cali-state.json")
    }

    private var photosDir: URL {
        let dir = appSupportDir.appendingPathComponent("cali-photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func loadLocalState() {
        if let data = try? Data(contentsOf: localStateURL),
           let decoded = try? JSONDecoder().decode(CaliState.self, from: data) {
            state = decoded
            syncWidgetSharedState(data: data)
        } else {
            state = CaliState.freshDefault()
            persistLocalState()
        }
    }

    private func persistLocalState() {
        guard let data = try? JSONEncoder().encode(state) else { return }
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
        try? FileManager.default.removeItem(at: photosDir.appendingPathComponent("\(id).jpg"))
        mutate { st in
            st.photos.removeAll { $0.id == id }
        }
    }
}
