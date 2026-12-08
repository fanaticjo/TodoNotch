import SwiftUI
import TodoCore

struct NotchView: View {
    @EnvironmentObject private var store: Store
    @State private var title = ""
    @State private var details = ""
    @State private var due = Date().addingTimeInterval(3600)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Decelerates while opening, accelerates while closing; off when the Mac has Reduce Motion on.
    /// Closing must stay shorter than the delay before NotchController shrinks the panel.
    private var motion: Animation? {
        if reduceMotion { return nil }
        switch store.shown {
        case .collapsed: return .easeIn(duration: 0.22)
        case .reminder: return .smooth(duration: 0.5)
        case .list: return .smooth(duration: 0.35)
        }
    }

    var body: some View {
        let today = store.todos.today(now: store.now)
        let mode = store.shown
        let size = store.size(mode)
        let top = store.notch.height
        let radius: CGFloat = mode == .collapsed ? 9 : 26

        // Every layer keeps its full size; the black shape grows and shrinks over them.
        ZStack(alignment: .top) {
            header(today.filter { !$0.done })
                .frame(width: store.collapsedSize.width, height: top)
                .offset(x: mode == .collapsed ? 0 : -Store.wing / 2) // keeps the wing left of the notch
            list(today)
                .frame(width: store.listSize.width, height: store.listSize.height - top)
                .padding(.top, top)
                .opacity(mode == .list ? 1 : 0)
                .allowsHitTesting(mode == .list)
            reminder
                .frame(width: store.reminderSize.width, height: store.reminderSize.height - top, alignment: .top)
                .padding(.top, top)
                .opacity(mode == .reminder ? 1 : 0)
                .offset(y: mode == .reminder ? 0 : -12) // slides down with the shape
                .allowsHitTesting(mode == .reminder)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .background(Color.black)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                          style: .continuous))
        .contentShape(Rectangle())
        .onHover { store.hovering = $0 }
        .contextMenu { Button("Quit TodoNotch") { NSApp.terminate(nil) } }
        .shadow(color: Color.orange.opacity(mode == .reminder ? 0.55 : 0), radius: 14, y: 4)
        .offset(x: mode == .collapsed && !store.panelIsCollapsed ? -Store.wing / 2 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea() // the panel deliberately sits in the notch safe area
        .animation(motion, value: mode)
        .animation(motion, value: size)
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: today)
        .onChange(of: mode) { _, mode in
            if mode == .list && title.isEmpty { due = Date().addingTimeInterval(3600) }
        }
        .environment(\.colorScheme, .dark)
    }

    /// Shown when an alarm fires: only the todos being reminded, with Done and Snooze.
    private var reminder: some View {
        VStack(spacing: 0) {
            ForEach(store.remindingTodos) { todo in
                VStack(alignment: .leading, spacing: 6) {
                    Text("reminder")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.white.opacity(0.45))
                    HStack(spacing: 8) {
                        Circle().fill(Color.orange).frame(width: 7, height: 7)
                        Text(todo.title)
                            .font(.system(size: 16, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                        Text(todo.due, style: .time)
                            .font(.system(size: 12))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.45))
                    }
                    if let details = todo.details {
                        Text(linked(details))
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.6))
                            .lineLimit(2)
                            .frame(height: 32, alignment: .top)
                    }
                    HStack(spacing: 6) {
                        pill("Done", Color.orange, Color.black) { store.toggle(todo.id) }
                        Spacer()
                        Text("snooze")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.white.opacity(0.45))
                        ForEach([5, 15, 60], id: \.self) { minutes in
                            pill(minutes == 60 ? "1 h" : "\(minutes) min", Color.white.opacity(0.14), Color.white) {
                                store.snooze(todo.id, minutes: minutes)
                            }
                        }
                    }
                }
                .frame(height: Store.cardHeight(todo))
            }
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 20)
    }

    private func pill(_ label: String, _ fill: Color, _ text: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(text)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(fill, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    /// Sits left of the notch: a dot and the open count, orange while an alarm is ringing.
    private func header(_ open: [Todo]) -> some View {
        let ringing = open.first.map { $0.due <= store.now } ?? false
        return HStack(spacing: 5) {
            Circle().frame(width: 5, height: 5)
            Text("\(open.count)")
            Spacer(minLength: store.notch.width)
        }
        .font(.system(size: 11, weight: .medium))
        .monospacedDigit()
        .foregroundStyle(ringing ? Color.orange : Color.white.opacity(0.7))
        .padding(.leading, 10)
    }

    private func list(_ today: [Todo]) -> some View {
        VStack(spacing: 0) {
            if today.isEmpty {
                Text("Nothing for today")
                    .foregroundStyle(Color.white.opacity(0.35))
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 0) { ForEach(today) { row($0) } }
                }
            }
            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
            HStack(spacing: 8) {
                TextField("New todo", text: $title)
                    .textFieldStyle(.plain)
                    .onSubmit(add)
                DatePicker("", selection: $due, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.field)
                    .labelsHidden()
                    .fixedSize()
            }
            .frame(height: 36)
            TextField("Description, link or email (optional)", text: $details)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(Color.white.opacity(0.7))
                .onSubmit(add)
                .frame(height: 28)
        }
        .font(.system(size: 13))
        .foregroundStyle(Color.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }

    private func row(_ todo: Todo) -> some View {
        let ringing = !todo.done && todo.due <= store.now
        return HStack(spacing: 10) {
            Button { store.toggle(todo.id) } label: {
                Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(Color.white.opacity(todo.done ? 0.35 : 0.7))
            }
            .accessibilityLabel(todo.done ? "Mark not done" : "Mark done")
            Text(todo.title)
                .strikethrough(todo.done)
                .foregroundStyle(Color.white.opacity(todo.done ? 0.35 : 1))
                .lineLimit(1)
                .layoutPriority(1)
            if let details = todo.details {
                Text(linked(details))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.4))
                    .lineLimit(1)
                    .help(details) // full text on hover
            }
            Spacer()
            if ringing {
                Menu("Snooze") {
                    ForEach([5, 15, 60], id: \.self) { minutes in
                        Button("\(minutes) min") { store.snooze(todo.id, minutes: minutes) }
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            Text(todo.due, style: .time)
                .font(.system(size: 11))
                .monospacedDigit()
                .foregroundStyle(ringing ? Color.orange : Color.white.opacity(0.4))
        }
        .buttonStyle(.plain)
        .frame(height: CGFloat(Store.rowHeight))
        .contentShape(Rectangle())
        .contextMenu { Button("Delete") { store.delete(todo.id) } }
    }

    /// Turns URLs and email addresses in the details into clickable links.
    private func linked(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        else { return result }
        for match in detector.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let url = match.url, let range = Range<AttributedString.Index>(match.range, in: result)
            else { continue }
            result[range].link = url
            result[range].underlineStyle = .single
        }
        return result
    }

    private func add() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let note = details.trimmingCharacters(in: .whitespaces)
        store.add(title: trimmed, details: note.isEmpty ? nil : note, due: due)
        title = ""
        details = ""
    }
}
