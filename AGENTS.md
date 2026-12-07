# AGENTS.md

Guidance for coding agents working on Coffee, a macOS 14+ menu bar app that
keeps the Mac awake with an IOKit power assertion. Human-facing docs are in
`README.md`; the design and its reasoning are in `docs/superpowers/specs/`.

## Commands

Run everything through `make` from the repo root (`make help` lists targets).

| Task | Command |
|---|---|
| Compile check (debug) | `make build` |
| Run all tests | `make test` |
| Run some tests | `make test FILTER=KeepAwakeController` |
| Build `build/Coffee.app` | `make app` |
| Lint / auto-format | `make lint` / `make format` |
| Redraw the app icon | `make icon` |
| Check the assertion is held | `make verify` |

Before you say a change is done, run `make lint`, `make build` and `make test`. Run
`make app` too if you touched `Resources/`, `scripts/build-app.sh`, or the
`Coffee` target.

CI (`.github/workflows/ci.yml`, macOS 26 runner with Xcode) runs `make lint`
(strict: any warning fails), `make build`, `make test` and `make app`, then
uploads `Coffee.app`. Keep these targets working without the local sandbox flags.

`make install`, `make uninstall` and `make run` quit the running app and change
`/Applications`. Run them only when the user asks.

## Toolchain gotchas

- Only Command Line Tools are installed, not Xcode. There is no `.xcodeproj`
  and there must not be one. Don't use `xcodebuild` or `swift test` directly.
- Plain `swift test` can't find Swift Testing under Command Line Tools.
  `scripts/test.sh` (what `make test` runs) adds the framework and rpath
  flags.
- The code needs Swift 6.2+ (`isolated deinit`) and Swift 6 strict concurrency.
- In a sandboxed shell, SwiftPM can fail with "I/O error ... output-file-map.json"
  or "readonly database". That is the sandbox, not the code. Try
  `SWIFTPM_FLAGS=--disable-sandbox` first (every target passes it through).
  If it still fails, run the command outside the sandbox.

## Layout

- `Sources/CoffeeCore/`: all logic and state, with no UI imports. Everything
  that needs a test lives here.
- `Sources/Coffee/`: the thin SwiftUI/AppKit shell. `MenuBarExtra` UI, the
  login item (`SMAppService`), and wake/menu notifications.
- `Tests/CoffeeCoreTests/`: Swift Testing (`import Testing`, `@Test`,
  `#expect`), not XCTest. `Fakes.swift` has the test doubles.
- `scripts/`: the app bundle build, the test wrapper, and the icon generator.
- `Resources/`: `Info.plist` (`LSUIElement`, so there is no Dock icon) and
  `AppIcon.icns`, which is generated, so don't edit it by hand.

## Conventions

- Side effects go behind `@MainActor` protocols (`PowerAsserting`, `Ticking`),
  and `KeepAwakeController` gets them through its initializer along with
  `UserDefaults` and a `now` clock. New system calls should follow the same
  pattern, with a fake in `Tests/CoffeeCoreTests/Fakes.swift`.
- State is `@Observable` and `@MainActor`. Don't add Combine,
  `ObservableObject`, or `DispatchQueue` hops.
- Tests get a fresh `UserDefaults(suiteName: UUID().uuidString)` and a fixed
  clock. Never touch `.standard` or the real clock in tests.
- Style: 4-space indent, lines of 120 columns or fewer (see `.swift-format`).
  `make lint` reports no warnings. Keep it that way, and run `make format`
  before you finish a change.
- No third-party dependencies. The app uses only Apple frameworks.

## Product invariants (don't break these)

- Keep Awake starts **off** on every launch. The on/off state is never
  restored. Only `keepDisplayOn` and `lastDuration` are saved.
- Never leave the Mac stuck awake. Release the assertion on every off path,
  including timer expiry, errors, and deinit.
- Ask for no Accessibility, Input Monitoring, or admin permissions, and don't
  simulate keyboard or mouse input.
- It lives only in the menu bar: no Dock icon and no main window.
- Out of scope: closed-lid mode, notarization and App Store distribution,
  auto-update.

## Git

- Commit only when the user asks.
- Don't add author or co-author trailers to commits.
- `build/` and `.build/` are build output and are ignored. Never commit them.
