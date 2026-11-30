import FirebaseFirestore
import Foundation
import UIKit

/// Each install writes its own slot. Other devices can copy a checkpoint
/// from that slot without overwriting it.
final class CloudSaveStore {
    private let deviceID: String = {
        if let id = UIDevice.current.identifierForVendor { return id.uuidString }
        let key = "cloudSaveDeviceID"
        if let value = UserDefaults.standard.string(forKey: key) { return value }
        let value = UUID().uuidString
        UserDefaults.standard.set(value, forKey: key)
        return value
    }()
    private var submitted: [String: Data] = [:]

    private func slots(uid: String, map: MapDefinition) -> CollectionReference {
        Firestore.firestore().collection("playerSaves").document(uid)
            .collection("maps").document(map.saveID).collection("devices")
    }

    func upload(_ run: SavedRun, uid: String, map: MapDefinition) {
        guard AuthManager.shared.currentUserID == uid else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let payload = try? encoder.encode(run) else { return }
        let slot = slots(uid: uid, map: map).document(deviceID)
        guard submitted[slot.path] != payload else { return }
        submitted[slot.path] = payload

        // Firestore persists pending writes offline. A failed upload stays on
        // disk and is eligible for another attempt at the next foreground.
        let finished: (Error?) -> Void = { [weak self] error in
            guard error != nil else { return }
            DispatchQueue.main.async {
                guard let self, self.submitted[slot.path] == payload else { return }
                self.submitted.removeValue(forKey: slot.path)
            }
        }
        if let checkpoint = run.checkpoint {
            slot.setData(["payload": payload, "savedAt": Timestamp(date: checkpoint.updatedAt)],
                         completion: finished)
        } else {
            slot.delete(completion: finished)
        }
    }

    func checkpoints(uid: String, map: MapDefinition) async throws -> [GameCheckpoint] {
        // Ask the server for other devices' latest saves. Local Continue is
        // available independently, including when this request is offline.
        let result = try await slots(uid: uid, map: map).getDocuments(source: .server)
        return result.documents.compactMap { document -> GameCheckpoint? in
            guard document.documentID != deviceID,
                  let payload = document.data()["payload"] as? Data,
                  let run = try? JSONDecoder().decode(SavedRun.self, from: payload), run.version == 1,
                  let checkpoint = run.checkpoint, checkpoint.isValid,
                  checkpoint.mapID == map.saveID else { return nil }
            return checkpoint
        }.sorted { $0.updatedAt > $1.updatedAt }
    }
}
