import Foundation
import SwiftData

/// Export all Pingping data as JSON for Muse board import.
/// Manual share-sheet export; no network, no data leaves device until user shares.
struct MuseSyncExport: Codable {
    var exportedAt: String
    var walks: [WalkDTO]
    var dailyLogs: [DailyLogDTO]
    var careHabits: [HabitDTO]
    var careCycles: [CycleDTO]
    var dogFriends: [FriendDTO]
    var profile: ProfileDTO?

    struct WalkDTO: Codable {
        var id: String; var startDate: String; var endDate: String?
        var durationSeconds: Int; var distanceMeters: Double
        var peeCount: Int; var poopCount: Int; var meetsDailyGoal: Bool; var points: [PointDTO]; var peeSpots: [PointDTO]; var poopSpots: [PointDTO]
    }
    struct PointDTO: Codable { var latitude: Double; var longitude: Double; var timestamp: String }
    struct DailyLogDTO: Codable {
        var id: String; var date: String; var completedHabitIDs: [String]
        var healthOK: Bool; var cleanOK: Bool; var perfectScore: Int; var sunTier: String
    }
    struct HabitDTO: Codable { var id: String; var name: String; var emoji: String; var enabled: Bool; var isAuto: Bool; var sortOrder: Int }
    struct CycleDTO: Codable { var id: String; var type: String; var cycleDays: Int; var lastDoneDate: String? }
    struct FriendDTO: Codable { var id: String; var name: String; var gender: String; var ageText: String; var intimacy: Int; var metDate: String; var avatarBase64: String?; var modelStatus: String; var modelBase64: String? }
    struct ProfileDTO: Codable { var id: String; var name: String; var breed: String; var birthday: String?; var avatarBase64: String?; var modelStatus: String; var modelBase64: String? }

    static func modelB64(_ url: URL?) -> String? { guard let u = ModelStorage.resolve(url), let d = try? Data(contentsOf: u) else { return nil }; return d.base64EncodedString() }
    static func makeJSON(context: ModelContext) throws -> Data {
        let iso = ISO8601DateFormatter()
        func s(_ d: Date?) -> String? { d.map { iso.string(from: $0) } }
        let walks = try context.fetch(FetchDescriptor<WalkRoute>()).map {
            WalkDTO(id: $0.id.uuidString, startDate: iso.string(from: $0.startDate), endDate: s($0.endDate),
                    durationSeconds: $0.durationSeconds, distanceMeters: $0.distanceMeters,
                    peeCount: $0.peeCount, poopCount: $0.poopCount, meetsDailyGoal: $0.meetsDailyGoal,
                    points: stride(from: 0, to: $0.points.count, by: 2).map { $0.points[$0] }.map { PointDTO(latitude: $0.latitude, longitude: $0.longitude, timestamp: iso.string(from: $0.timestamp)) },
                    peeSpots: $0.peeSpots.map { PointDTO(latitude: $0.latitude, longitude: $0.longitude, timestamp: iso.string(from: $0.timestamp)) },
                    poopSpots: $0.poopSpots.map { PointDTO(latitude: $0.latitude, longitude: $0.longitude, timestamp: iso.string(from: $0.timestamp)) })
        }
        let logs = try context.fetch(FetchDescriptor<DailyLog>()).map {
            DailyLogDTO(id: $0.id.uuidString, date: iso.string(from: $0.date),
                        completedHabitIDs: $0.completedHabitIDs.map(\.uuidString),
                        healthOK: $0.healthOK, cleanOK: $0.cleanOK, perfectScore: $0.perfectScore, sunTier: "\($0.sunTier)")
        }
        let habits = try context.fetch(FetchDescriptor<CareHabit>()).map {
            HabitDTO(id: $0.id.uuidString, name: $0.name, emoji: $0.emoji, enabled: $0.enabled, isAuto: $0.isAuto, sortOrder: $0.sortOrder)
        }
        let cycles = try context.fetch(FetchDescriptor<CareCycle>()).map {
            CycleDTO(id: $0.id.uuidString, type: "\($0.type)", cycleDays: $0.cycleDays, lastDoneDate: s($0.lastDoneDate))
        }
        let friends = try context.fetch(FetchDescriptor<DogFriend>()).map {
            FriendDTO(id: $0.id.uuidString, name: $0.name, gender: $0.gender, ageText: $0.ageText, intimacy: $0.intimacy, metDate: iso.string(from: $0.metDate), avatarBase64: $0.avatarData?.base64EncodedString(), modelStatus: "\($0.modelStatus)", modelBase64: modelB64($0.model3DLocalURL))
        }
        let profile = try context.fetch(FetchDescriptor<DogProfile>()).first.map {
            ProfileDTO(id: $0.id.uuidString, name: $0.name, breed: $0.breed, birthday: s($0.birthday), avatarBase64: $0.avatarData?.base64EncodedString(), modelStatus: "\($0.modelStatus)", modelBase64: modelB64($0.model3DLocalURL))
        }
        let payload = MuseSyncExport(exportedAt: iso.string(from: Date()), walks: walks, dailyLogs: logs, careHabits: habits, careCycles: cycles, dogFriends: friends, profile: profile)
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(payload)
    }

    static func exportFileURL(context: ModelContext) throws -> URL {
        let data = try makeJSON(context: context)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("pingping-sync.json")
        try data.write(to: url, options: .atomic)
        return url
    }
}

// retrigger build
