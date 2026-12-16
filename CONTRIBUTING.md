# Contributing to OpenSkydive

Thanks for your interest in contributing. OpenSkydive is a small, dependency-free
macOS menu-bar agent written in pure Swift.

## Ground rules

- Keep changes small and focused; one concern per file under `Sources/OpenSkydiveCore/`.
- No third-party dependencies. Standard Apple frameworks only.
- Core logic (parsing, safety, scaling) must stay testable without a GUI.
- Do not log or persist API keys anywhere except the macOS Keychain.

## Building and testing

This project builds with `swiftc` directly (no Xcode project, no third-party
packages). On machines with a full Xcode toolchain, `swift build` and
`swift test` also work via `Package.swift`.

```sh
# Build the binary and run the unit tests (custom check() harness, no XCTest)
./scripts/build.sh

# Package build/OpenSkydive.app
./scripts/make_app.sh
```

## Tests

Unit tests live in `Tests/OpenSkydiveCoreTests/main.swift` and use a tiny
`check(name, condition)` harness. Add coverage for any new pure logic
(action parsing, key-chord parsing, safety matching, coordinate scaling).

## Commit style

Commit each logical change with a short imperative message, e.g.
`Add safety keyword matcher`. Reference the milestone when relevant.

## Code style

- Follow the existing style (4-space indent, no external deps).
- Add comments only where behavior is non-obvious.

## Reporting issues

Open an issue with: macOS version, chip (Apple Silicon/Intel), what you tried,
expected vs. actual behavior, and any relevant log output. Do not include API keys.
