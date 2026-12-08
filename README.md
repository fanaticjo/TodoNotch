# TodoNotch

A macOS todo list that lives in the notch. Hover over the notch to see today's todos and add new ones, each with an optional description; links and email addresses in it are clickable.
Each todo has an alarm date and time. When the alarm is due, a reminder card for that todo drops down from the notch with a sound, and repeats every
5 minutes until you mark the todo done or snooze it (5, 15 or 60 minutes). Right-click a todo to delete it, or the panel to quit.

On a Mac screen without a notch (lid closed, external display only) it shows as a small pill at the
top centre of the main screen.

## Run

Needs macOS 14 or later and Xcode (the Command Line Tools alone build the app but cannot run the tests).

    swift run            # run from the terminal
    swift test           # nudge and "today" logic
    ./make-app.sh        # build TodoNotch.app for /Applications and Login Items

Todos are stored in `~/Library/Application Support/TodoNotch/todos.json`.
The app must be running for alarms to fire.
