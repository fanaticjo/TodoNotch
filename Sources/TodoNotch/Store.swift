import AppKit
import Combine
import TodoCore

@MainActor
final class Store: ObservableObject {
    @Published var todos: [Todo] = [] { didSet { save() } }
    @Published var now = Date()
    enum Mode { case collapsed, reminder, list }
    /// The mode the app wants. NotchController sizes the panel for it.
    @Published private(set) var mode = Mode.collapsed
    /// The mode the view draws. It trails `mode` so the panel is already big enough when the shape grows.
    @Published var shown = Mode.collapsed
    /// Todos whose alarm just fired. The reminder card shows only these.
    @Published private(set) var reminding: [UUID] = []
    /// Size of the physical notch (width 0 on a screen without one).
    @Published var notch = CGSize(width: 0, height: 24)

    /// The notch plus one small wing on its left for the open count.
    /// Nothing on the right: menu bar icons sit directly against the notch there.
    var collapsedSize: CGSize {
        CGSize(width: notch.width + Store.wing, height: notch.height)
    }

    static let wing: CGFloat = 44
    /// True while the panel is exactly the collapsed shape (set by NotchController).
    /// Larger panels are centred on the notch, so the view shifts the collapsed shape left inside them.
    @Published var panelIsCollapsed = true

    var remindingTodos: [Todo] {
        Array(todos.filter { reminding.contains($0.id) }.prefix(3))
    }

    var reminderSize: CGSize {
        let cards = max(remindingTodos.map(Store.cardHeight).reduce(0, +), Store.cardHeight(nil))
        return CGSize(width: max(collapsedSize.width, 340), height: notch.height + cards + 8)
    }

    /// Size of the black shape in the given mode.
    func size(_ mode: Mode) -> CGSize {
        switch mode {
        case .collapsed: return collapsedSize
        case .reminder: return reminderSize
        case .list: return listSize
        }
    }

    /// Grows with the list, up to 6 rows; the view lays out against the same numbers.
    var listSize: CGSize {
        let rows = min(todos.today(now: now).count, 6)
        let list = CGFloat(rows == 0 ? 36 : rows * Store.rowHeight)
        return CGSize(width: max(collapsedSize.width, 340), height: notch.height + list + 78)
    }

    static let rowHeight = 30
    /// A reminder card is two lines taller when the todo has details.
    static func cardHeight(_ todo: Todo?) -> CGFloat {
        todo?.details == nil ? 86 : 124
    }
    /// Clear space the panel keeps around the reminder so its glow is not cut off.
    static let glowMargin: CGFloat = 40

    var hovering = false {
        didSet {
            if hovering { refreshMode(); return }
            // Resizing the panel under the mouse can report a brief exit; wait before closing.
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(150))
                self?.refreshMode()
            }
        }
    }
    /// True while the text field has keyboard focus, so the list stays open while you type.
    var pinned = false { didSet { refreshMode() } }
    private var reminderUntil = Date.distantPast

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

    func add(title: String, details: String?, due: Date) {
        todos.append(Todo(title: title, details: details, due: due))
    }

    func toggle(_ id: UUID) {
        update(id) { $0.done.toggle() }
        dismissReminder(id)
    }

    func snooze(_ id: UUID, minutes: Int) {
        update(id) { $0.snooze(minutes: minutes, now: Date()) }
        dismissReminder(id)
    }

    func delete(_ id: UUID) {
        todos.removeAll { $0.id == id }
        dismissReminder(id)
    }

    private func update(_ id: UUID, _ change: (inout Todo) -> Void) {
        guard let i = todos.firstIndex(where: { $0.id == id }) else { return }
        change(&todos[i])
    }

    private func dismissReminder(_ id: UUID) {
        reminding.removeAll { $0 == id }
        refreshMode()
    }

    private func tick() {
        now = Date()
        var copy = todos
        let fired = copy.fireNudges(now: now)
        if !fired.isEmpty {
            todos = copy
            reminding = fired.map(\.id)
            reminderUntil = now.addingTimeInterval(20)
            NSSound(named: "Glass")?.play()
        }
        refreshMode()
    }

    private func refreshMode() {
        // An unanswered reminder closes after 20 s, but not while the mouse is on it.
        if !reminding.isEmpty && !hovering && Date() >= reminderUntil { reminding = [] }
        let value: Mode
        if pinned { value = .list } // do not pull the form away mid-typing
        else if !reminding.isEmpty { value = .reminder }
        else { value = hovering ? .list : .collapsed }
        if value != mode { mode = value }
    }

    private func save() {
        do {
            try JSONEncoder().encode(todos).write(to: file, options: .atomic)
        } catch {
            NSLog("TodoNotch: could not save todos: \(error)")
        }
    }
}
