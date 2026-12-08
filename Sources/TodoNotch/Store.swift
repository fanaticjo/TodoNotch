import AppKit
import Combine
import TodoCore

@MainActor
final class Store: ObservableObject {
    @Published var todos: [Todo] = [] { didSet { save() } }
    @Published var now = Date()
    @Published private(set) var expanded = false
    /// Size of the physical notch (width 0 on a screen without one).
    @Published var notch = CGSize(width: 0, height: 24)

    /// Just the notch when nothing is open; otherwise a wing on each side for the count and next alarm.
    var collapsedSize: CGSize {
        let hasOpen = todos.today(now: now).contains { !$0.done }
        return CGSize(width: max(notch.width + (hasOpen ? 140 : 0), 140), height: notch.height)
    }

    /// Grows with the list, up to 6 rows; the view lays out against the same numbers.
    var expandedSize: CGSize {
        let rows = min(todos.today(now: now).count, 6)
        let list = CGFloat(rows == 0 ? 36 : rows * Store.rowHeight)
        return CGSize(width: max(collapsedSize.width, 340), height: notch.height + list + 50)
    }

    static let rowHeight = 30

    var hovering = false { didSet { refreshExpanded() } }
    /// True while the panel has keyboard focus, so it stays open while you type.
    var pinned = false { didSet { refreshExpanded() } }
    private var nudgeShownUntil = Date.distantPast

    private let file: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TodoNotch")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("todos.json")
    }()

    init() {
        if let data = try? Data(contentsOf: file) {
            if let saved = try? JSONDecoder().decode([Todo].self, from: data) {
                let startOfToday = Calendar.current.startOfDay(for: Date())
                todos = saved.filter { !($0.done && $0.due < startOfToday) }
            } else {
                // Keep an unreadable file so the next save does not destroy it.
                try? data.write(to: file.appendingPathExtension("bad"))
            }
        }
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        // .common keeps alarms firing while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
    }

    func add(title: String, due: Date) {
        todos.append(Todo(title: title, due: due))
    }

    func toggle(_ id: UUID) {
        update(id) { $0.done.toggle() }
    }

    func snooze(_ id: UUID, minutes: Int) {
        update(id) { $0.snooze(minutes: minutes, now: Date()) }
    }

    func delete(_ id: UUID) {
        todos.removeAll { $0.id == id }
    }

    private func update(_ id: UUID, _ change: (inout Todo) -> Void) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        change(&todos[i])
    }

    private func tick() {
        now = Date()
        var copy = todos
        if !copy.fireNudges(now: now).isEmpty {
            todos = copy
            nudgeShownUntil = now.addingTimeInterval(20)
            NSSound(named: "Glass")?.play()
        }
        refreshExpanded()
    }

    private func refreshExpanded() {
        let value = hovering || pinned || Date() < nudgeShownUntil
        if value != expanded { expanded = value }
    }

    private func save() {
        do {
            try JSONEncoder().encode(todos).write(to: file, options: .atomic)
        } catch {
            NSLog("TodoNotch: could not save todos: \(error)")
        }
    }
}
