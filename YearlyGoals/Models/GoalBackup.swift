import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct GoalBackupItem: Codable {
    let id: UUID
    let title: String
    let notes: String
    let year: Int
    let categoryRaw: String
    let kindRaw: String
    let isCompleted: Bool
    let currentValue: Int
    let targetValue: Int
    let unit: String
    let sortOrder: Int
    let createdAt: Date
    let completedAt: Date?
    let reminderRepeatRaw: String?
    let reminderDate: Date?
    let reminderIntervalHours: Int?

    init(from goal: YearlyGoal) {
        self.id = goal.id
        self.title = goal.title
        self.notes = goal.notes
        self.year = goal.year
        self.categoryRaw = goal.categoryRaw
        self.kindRaw = goal.kindRaw
        self.isCompleted = goal.isCompleted
        self.currentValue = goal.currentValue
        self.targetValue = goal.targetValue
        self.unit = goal.unit
        self.sortOrder = goal.sortOrder
        self.createdAt = goal.createdAt
        self.completedAt = goal.completedAt
        self.reminderRepeatRaw = goal.reminderRepeatRaw
        self.reminderDate = goal.reminderDate
        self.reminderIntervalHours = goal.reminderIntervalHours
    }

    func toModel() -> YearlyGoal {
        YearlyGoal(
            id: id,
            title: title,
            notes: notes,
            year: year,
            category: GoalCategory(rawValue: categoryRaw) ?? .personal,
            kind: GoalKind(rawValue: kindRaw) ?? .checklist,
            isCompleted: isCompleted,
            currentValue: currentValue,
            targetValue: targetValue,
            unit: unit,
            sortOrder: sortOrder,
            createdAt: createdAt,
            completedAt: completedAt,
            reminderRepeat: GoalReminderRepeat(rawValue: reminderRepeatRaw ?? "") ?? .none,
            reminderDate: reminderDate,
            reminderIntervalHours: reminderIntervalHours ?? 1
        )
    }
}

struct GoalBackupPayload: Codable {
    let version: Int
    let exportedAt: Date
    let goals: [GoalBackupItem]
}

struct GoalBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(goals: [YearlyGoal]) {
        let payload = GoalBackupPayload(
            version: 1,
            exportedAt: Date(),
            goals: goals.map(GoalBackupItem.init(from:))
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        self.data = (try? encoder.encode(payload)) ?? Data()
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }

    static func decode(from data: Data) throws -> [GoalBackupItem] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(GoalBackupPayload.self, from: data)
        return payload.goals
    }
}
