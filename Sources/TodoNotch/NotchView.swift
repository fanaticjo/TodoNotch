import SwiftUI
import TodoCore

struct NotchView: View {
    @EnvironmentObject private var store: Store
    @State private var title = ""
    @State private var due = Date().addingTimeInterval(3600)

    var body: some View {
        let today = store.todos.today(now: store.now)
        let open = today.filter { !$0.done }

        VStack(spacing: 0) {
            // Sits beside the notch: open count on the left, next alarm on the right.
            HStack {
                Label("\(open.count)", systemImage: "checklist")
                Spacer(minLength: store.notch.width)
                if let next = open.first {
                    Text(next.due, style: .time)
                        .foregroundStyle(next.due <= store.now ? Color.orange : Color.white)
                }
            }
            .font(.system(size: 11, weight: .medium))
            .padding(.horizontal, 8)
            .frame(height: store.notch.height)

            if store.expanded {
                VStack(spacing: 10) {
                    if today.isEmpty {
                        Text("Nothing for today").foregroundStyle(Color.gray)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 8) { ForEach(today) { row($0) } }
                        }
                    }
                    HStack {
                        TextField("New todo", text: $title)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(add)
                        DatePicker("", selection: $due, displayedComponents: [.date, .hourAndMinute])
                            .datePickerStyle(.stepperField)
                            .labelsHidden()
                            .fixedSize()
                        Button(action: add) { Image(systemName: "plus.circle.fill") }
                            .buttonStyle(.plain)
                    }
                    Button("Quit") { NSApp.terminate(nil) }
                        .buttonStyle(.plain)
                        .font(.caption)
                        .foregroundStyle(Color.gray)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(12)
            }
        }
        .foregroundStyle(Color.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea() // the panel deliberately sits in the notch safe area
        .background(Color.black)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 12, bottomTrailingRadius: 12))
        .contentShape(Rectangle())
        .onHover { store.hovering = $0 }
        .onChange(of: store.expanded) { _, open in
            if open && title.isEmpty { due = Date().addingTimeInterval(3600) }
        }
        .environment(\.colorScheme, .dark)
    }

    private func row(_ todo: Todo) -> some View {
        let ringing = !todo.done && todo.due <= store.now
        return HStack(spacing: 8) {
            Button { store.toggle(todo.id) } label: {
                Image(systemName: todo.done ? "checkmark.circle.fill" : "circle")
            }
            .accessibilityLabel(todo.done ? "Mark not done" : "Mark done")
            Text(todo.title)
                .strikethrough(todo.done)
                .foregroundStyle(todo.done ? Color.gray : Color.white)
                .lineLimit(1)
            Spacer()
            Text(todo.due, style: .time)
                .foregroundStyle(ringing ? Color.orange : Color.gray)
            if ringing {
                Menu("Snooze") {
                    ForEach([5, 15, 60], id: \.self) { minutes in
                        Button("\(minutes) min") { store.snooze(todo.id, minutes: minutes) }
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            Button { store.delete(todo.id) } label: { Image(systemName: "xmark") }
                .accessibilityLabel("Delete")
        }
        .buttonStyle(.plain)
    }

    private func add() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        store.add(title: trimmed, due: due)
        title = ""
    }
}
