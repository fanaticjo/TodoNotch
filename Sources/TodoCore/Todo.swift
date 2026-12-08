import Foundation

public let nudgeInterval: TimeInterval = 5 * 60

public struct Todo: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var title: String
    /// Optional so todos saved before this field existed still load.
    public var details: String?
    public var due: Date
    public var done = false
    /// When the alarm fires next. Starts at `due`; each nudge and each snooze moves it.
    public var nextNudge: Date

    public init(title: String, details: String? = nil, due: Date) {
        self.title = title
        self.details = details
        self.due = due
        self.nextNudge = due
    }

    public mutating func snooze(minutes: Int, now: Date) {
        nextNudge = now.addingTimeInterval(TimeInterval(minutes * 60))
    }
}

public extension Array where Element == Todo {
    /// Todos the notch shows: due today, plus anything overdue and still open.
    func today(now: Date, calendar: Calendar = .current) -> [Todo] {
        filter { calendar.isDate($0.due, inSameDayAs: now) || (!$0.done && $0.due < now) }
            .sorted { $0.due < $1.due }
    }

    /// Returns the open todos whose alarm is due and schedules each one's next nudge.
    mutating func fireNudges(now: Date) -> [Todo] {
        var fired: [Todo] = []
        for i in indices where !self[i].done && self[i].nextNudge <= now {
            self[i].nextNudge = now.addingTimeInterval(nudgeInterval)
            fired.append(self[i])
        }
        return fired
    }
}
