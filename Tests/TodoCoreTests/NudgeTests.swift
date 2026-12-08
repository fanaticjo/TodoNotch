import XCTest
@testable import TodoCore

final class NudgeTests: XCTestCase {
    func testNudgesEveryFiveMinutesUntilSnoozedOrDone() {
        let due = Date(timeIntervalSince1970: 1_000_000)
        var todos = [Todo(title: "a", due: due)]

        XCTAssertTrue(todos.fireNudges(now: due - 1).isEmpty)
        XCTAssertEqual(todos.fireNudges(now: due).count, 1)
        XCTAssertTrue(todos.fireNudges(now: due + 299).isEmpty)
        XCTAssertEqual(todos.fireNudges(now: due + 300).count, 1)

        todos[0].snooze(minutes: 15, now: due + 300)
        XCTAssertTrue(todos.fireNudges(now: due + 300 + 899).isEmpty)
        XCTAssertEqual(todos.fireNudges(now: due + 300 + 900).count, 1)

        todos[0].done = true
        XCTAssertTrue(todos.fireNudges(now: .distantFuture).isEmpty)
    }

    func testTodayKeepsOverdueOpenTodosAndDropsOtherDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSince1970: 1_000_000) // 1970-01-12 13:46 UTC
        var doneYesterday = Todo(title: "done yesterday", due: now - 86_400)
        doneYesterday.done = true
        let todos = [
            Todo(title: "tomorrow", due: now + 86_400),
            Todo(title: "later today", due: now + 3_600),
            Todo(title: "open yesterday", due: now - 86_400),
            doneYesterday,
        ]
        XCTAssertEqual(todos.today(now: now, calendar: calendar).map(\.title), ["open yesterday", "later today"])
    }

    func testTodosSavedBeforeDetailsExistedStillLoad() throws {
        let old = #"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","title":"a","due":0,"done":false,"nextNudge":0}]"#
        let todos = try JSONDecoder().decode([Todo].self, from: Data(old.utf8))
        XCTAssertEqual(todos.first?.title, "a")
        XCTAssertNil(todos.first?.details)
    }
}
