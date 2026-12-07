# Coffee ☕

A small macOS menu bar app that keeps your Mac awake.

Click the cup in the menu bar to turn **Keep Awake** on or off. You can pick
how long it stays on, and you can choose whether the display stays on too.
Turning it off doesn't quit the app. Coffee needs no special permissions, and
because it uses the system power-assertion API, macOS ends its hold on its own
if the app quits or crashes. Your Mac can't get stuck awake.

## Features

- Turn Keep Awake on or off from the menu bar. The icon shows which state
  it's in.
- Durations: indefinitely, 30 min, 1 h, 2 h, 4 h, or until a chosen hour. The
  menu shows the time left.
- **Keep display on** (on by default). Turn it off to keep the system awake
  and still let the screen sleep.
- Optional **Launch at login**.
- Keep Awake always starts off when the app launches. It remembers your
  display and duration choices.

## Requirements

- macOS 14 Sonoma or later
- A Swift 6.2+ toolchain. Command Line Tools are enough, and Xcode isn't
  needed:

  ```sh
  xcode-select --install
  ```

## Quick start

```sh
make install   # build, ad-hoc sign, and install to /Applications/Coffee.app
```

Then open **Coffee** from `/Applications`. To try it without installing:

```sh
make run       # build build/Coffee.app and launch it
```

## Make targets

Run `make help` for the full list.

| Target | What it does |
|---|---|
| `make build` | Debug build (fast compile check) |
| `make release` | Optimized release build |
| `make app` | Assemble and ad-hoc sign `build/Coffee.app` |
| `make install` | Build and install to `/Applications`, restarting a running copy |
| `make uninstall` | Quit Coffee and remove it from `/Applications` |
| `make run` | Build the app and launch it from `build/` |
| `make test` | Run the test suite; `make test FILTER=<pattern>` to narrow it |
| `make lint` / `make format` | Check or apply `swift-format` style |
| `make icon` | Redraw `Resources/AppIcon.icns` (only after changing the icon) |
| `make verify` | Show whether Coffee is holding a power assertion right now |
| `make clean` | Remove `.build/` and `build/` |

In sandboxed shells, such as some coding agents, pass
`SWIFTPM_FLAGS=--disable-sandbox` to any target, for example
`make test SWIFTPM_FLAGS=--disable-sandbox`.

## Verify it works

With Keep Awake on:

```sh
make verify
# or: pmset -g assertions | grep "Coffee: Keep Awake"
```

## Project layout

```text
Sources/
  CoffeeCore/   Keep-awake logic, timer, durations, formatting (no UI, fully tested)
  Coffee/       SwiftUI MenuBarExtra app, login item, system notifications
Tests/
  CoffeeCoreTests/   Swift Testing suite with fakes for IOKit and the timer
Resources/      Info.plist (menu-bar-only app) and AppIcon.icns
scripts/        build-app.sh, test.sh, make-icon.swift
docs/           Design spec and implementation plan
```

## How it works

When Keep Awake is on, Coffee holds a `PreventUserIdleDisplaySleep` power
assertion through `IOPMAssertionCreateWithName`. With **Keep display on**
off, it holds `PreventUserIdleSystemSleep` instead. It releases the assertion
when you turn Keep Awake off, when the timer ends, or when the app quits. It
doesn't fake any keyboard or mouse input.

## Known limits

- It works only with the lid open. Closing the lid still puts the Mac to sleep.
- The app is ad-hoc signed and not notarized. If Gatekeeper blocks it,
  right-click the app and choose **Open**.
- Launch at login may need your approval in **System Settings › General ›
  Login Items**.
- Coffee doesn't keep you showing as "Active" in chat apps like Teams or Slack.

## Contributing

See [`AGENTS.md`](AGENTS.md) for conventions, invariants, and the checks to
run before sending a change. It's written for coding agents, and it applies
to people too.
