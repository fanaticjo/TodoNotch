# TodoNotch

Your Mac's notch, now a to-do list that won't let you forget.

![TodoNotch demo](docs/demo.gif)

[Website](https://fanaticjo.github.io/TodoNotch/) · [Watch the 20-second video with sound](https://fanaticjo.github.io/TodoNotch/)

TodoNotch puts today's to-dos in the MacBook notch. There is no window and no Dock icon. When a to-do is due, a reminder drops down from the notch with a chime and keeps nudging you every 5 minutes until you mark it done or snooze it.

## Features

- **Lives in the notch.** A small count sits beside the notch. Hover over it to see today's to-dos.
- **Quick to add.** Type a title, pick a date and time, and press Return.
- **Details with links.** Add a description, a link or an email address to any to-do. Links and email addresses are clickable.
- **Reminders that don't give up.** When a to-do is due, a card drops down from the notch with a sound and an orange glow. It comes back every 5 minutes until you click **Done** or snooze it for 5 minutes, 15 minutes or 1 hour.
- **Stays out of the way.** Nothing covers your menu bar icons while the notch is closed, and it follows the macOS Reduce Motion setting.
- **Works with an external display.** With the lid open, it stays on the built-in screen. With the lid closed, it shows as a small pill at the top of the main display.
- **Private.** To-dos are saved only on your Mac, in `~/Library/Application Support/TodoNotch/todos.json`. Nothing is sent anywhere.

## Requirements

- macOS 14 Sonoma or later
- A MacBook with a notch works best. Other Macs get the pill at the top of the screen.
- The Swift toolchain, from the Xcode Command Line Tools or from Xcode. Running the tests needs full Xcode.

## Install

1. Install the Command Line Tools if you don't have them:

   ```sh
   xcode-select --install
   ```

2. Get the code and build the app:

   ```sh
   git clone https://github.com/fanaticjo/TodoNotch.git
   cd TodoNotch
   ./make-app.sh
   ```

3. Move the app to Applications and open it:

   ```sh
   mv TodoNotch.app /Applications/
   open /Applications/TodoNotch.app
   ```

4. To start it automatically, open **System Settings > General > Login Items** and add **TodoNotch** under "Open at Login".

The app is built on your own Mac, so macOS doesn't ask you to approve a download from an unknown developer.

To try it without installing, run `swift run` in the project folder. It runs until you close the terminal or press Ctrl-C.

## Use

| To | Do this |
|---|---|
| See today's to-dos | Hover over the notch |
| Add a to-do | Hover, type a title, add details if you want, pick the date and time, and press Return |
| Mark a to-do done | Click the circle next to it, or **Done** on its reminder |
| Snooze a reminder | Click **5 min**, **15 min** or **1 h** on the card |
| Delete a to-do | Right-click it and choose **Delete** |
| Quit | Right-click the panel and choose **Quit TodoNotch** |

The list shows to-dos due today, plus any earlier ones that are still open. Completed to-dos disappear the next day.

Reminders only fire while the app is running, so add it to Login Items.

## Update

```sh
cd TodoNotch
git pull
./make-app.sh
rm -rf /Applications/TodoNotch.app && mv TodoNotch.app /Applications/
```

Quit the running copy (right-click the notch, **Quit TodoNotch**) before you replace it, then open it again. Your to-dos are kept.

## Uninstall

Quit the app, then:

```sh
rm -rf /Applications/TodoNotch.app
rm -rf ~/Library/Application\ Support/TodoNotch
```

The second line deletes your saved to-dos. Also remove TodoNotch from Login Items.

## Development

```sh
swift run     # run from the terminal
swift test    # tests for the nudge, snooze and "today" logic (needs Xcode)
```

| Path | What it holds |
|---|---|
| `Sources/TodoCore` | The to-do model and the nudge and snooze rules, with no UI |
| `Sources/TodoNotch` | The app: the notch panel, its views, and storage |
| `Tests/TodoCoreTests` | Unit tests for `TodoCore` |
| `make-app.sh` | Builds `TodoNotch.app` from the Swift package |

macOS has no public API for the notch. The app draws a borderless panel over the notch area, using the notch size that `NSScreen` reports on macOS 12 and later.
