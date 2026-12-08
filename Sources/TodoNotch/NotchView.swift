import SwiftUI
import TodoCore

struct NotchView: View {
    @EnvironmentObject private var store: Store
    @State private var title = ""
    @State private var time = Date().addingTimeInterval(3600)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Decelerates while opening, accelerates while closing; off when the Mac has Reduce Motion on.
    /// Must stay shorter than the delay before NotchController shrinks the panel.
    private var motion: Animation? {
        if reduceMotion { return nil }
        return store.expanded ? .smooth(duration: 0.35) : .easeIn(duration: 0.22)
    }

    var body: some View {
        let today = store.todos.today(now: store.now)
        let size = store.expanded ? store.expandedSize : store.collapsedSize
        let radius: CGFloat = store.expanded ? 20 : 9

        // Both layers keep their full size; the black shape grows and shrinks over them.
        ZStack(alignment: .top) {
            header(today.filter { !$0.done })
                .frame(width: store.collapsedSize.width, height: store.notch.height)
            content(today)
                .frame(width: store.expandedSize.width, height: store.expandedSize.height - store.notch.height)
                .padding(.top, store.notch.height)
                .opacity(store.expanded ? 1 : 0)
                .allowsHitTesting(store.expanded)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .background(Color.black)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                          style: .continuous))
        .contentShape(Rectangle())
        .onHover { store.hovering = $0 }
        .contextMenu { Button("Quit TodoNotch") { NSApp.terminate(nil) } }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea() // the panel deliberately sits in the notch safe area
        .animation(motion, value: size)
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: today)
        .onChange(of: store.expanded) { _, open in
            if open && title.isEmpty { time = Date().addingTimeInterval(3600) }
        }
        .environment(\.colorScheme, .dark)
    }

    /// Sits beside the notch: open count on the left, next alarm on the right. Empty when nothing is open.
    private func header(_ open: [Todo]) -> some View {
        let ringing = open.first.map { $0.due <= store.now } ?? false
        return HStack(spacing: 5) {
            if let next = open.first {
                Circle().frame(width: 5, height: 5)
                Text("\(open.count)")
                Spacer(minLength: store.notch.width)
                Text(next.due, style: .time)
            }
        }
        .font(.system(size: 11, weight: .medium))
        .monospacedDigit()
        .foregroundStyle(ringing ? Color.orange : Color.white.opacity(0.7))
        .padding(.horizontal, 10)
    }

    private func content(_ today: [Todo]) -> some View {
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
                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.field)
                    .labelsHidden()
                    .fixedSize()
            }
            .frame(height: 36)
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

    private func add() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        // The picker holds a time only: the alarm is the next time the clock shows it.
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        let due = Calendar.current.nextDate(after: Date(), matching: parts, matchingPolicy: .nextTime) ?? time
        store.add(title: trimmed, due: due)
        title = ""
    }
}
