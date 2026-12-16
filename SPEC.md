# OpenSkydive — build spec

An open-source, BYOK (bring-your-own-key) desktop agent for macOS, in the spirit of OpenAI's Skydive:
you speak or type a goal, it sees your screen live, moves the mouse, clicks, types, and shows an on-screen overlay.

- Repo: https://github.com/Reag24/openskydive
- License: MIT
- Stack: pure Swift (SwiftPM), macOS 14+, no Xcode project required, no third-party deps.
- Build: `swift build -c release` → binary → packaged into `OpenSkydive.app` via `scripts/make_app.sh` (Info.plist + ad-hoc codesign).

## v0.1 scope (ship this)

1. **Menu-bar app** (LSUIElement) with a status item: Start/Stop session, Settings…, Quit.
2. **Global hotkey** ⌥Space toggles a session (Carbon RegisterEventHotKey).
3. **Floating control bar** (NSPanel, non-activating) — text field to type a goal, mic toggle (push-to-talk optional),
   status text, Stop button.
4. **Screen capture**: ScreenCaptureKit `SCStream` capturing the main display at up to 4 fps, downscaled to ~1280px wide JPEG @ 0.6 quality. Capture only while session active.
5. **Audio (optional in v0.1)**: mic capture via AVAudioEngine + streaming to an OpenAI-compatible transcription endpoint (`/v1/audio/transcriptions`, e.g. whisper). If no key/endpoint, the mic button is hidden. Text input must always work.
6. **LLM agent loop** (OpenAI-compatible `POST {baseURL}/chat/completions`):
   - messages: system prompt (tools + rules), user goal, then each step: latest screenshot as image_url (base64 jpeg) + text.
   - model returns JSON action(s). Supported actions:
     `{"action":"click","x":123,"y":456,"button":"left","clicks":1}`,
     `{"action":"move","x":..,"y":..}`,
     `{"action":"type","text":"..."}`,
     `{"action":"key","keys":"cmd+s"}` (modifiers cmd/shift/alt/ctrl + key),
     `{"action":"scroll","dx":0,"dy":-300}`,
     `{"action":"wait","ms":500}`,
     `{"action":"annotate","text":"...","box":[x,y,w,h]}` (overlay only),
     `{"action":"done","summary":"..."}`.
   - Parse tolerantly (JSON in code fences, arrays of actions, single object).
   - Safety: if the action is destructive/irreversible (keywords: delete, send, submit, purchase, pay, confirm, erase, format, uninstall, logout, quit) → require confirm dialog (NSAlert) before executing.
   - Hard stop: Esc twice or Stop button or moving the physical mouse aborts the current action stream. (Detect user input override via CGEventTap or check mouse position drift.)
   - Loop cap: max N steps (default 40), max wall time 10 min per goal.
7. **Input injection** via CGEvent: mouse move (smooth, ~200ms), left/right click, double-click, drag, scroll wheel, unicode typing (batched chunks), modifier key chords. Needs Accessibility permission.
8. **Overlay window**: borderless transparent click-through NSWindow at `.statusBar`/`.screenSaver` level on the main screen. Draws: progress text bubble bottom-center (what it's doing), annotation boxes/circles highlighting coordinates. Auto-clears on new action.
9. **Settings window** (SwiftUI or AppKit):
   - Provider preset dropdown: DeepSeek (`https://api.deepseek.com`), OpenAI, OpenRouter, Custom.
   - Base URL, model name, API key (stored in macOS Keychain via Security framework), optional vision model override.
   - Max steps, max fps, capture size, "ask before risky actions" toggle, hotkey.
   - Stored config also readable from `~/.openskydive.json` (endpoint, model, maxSteps, fps) — key always from Keychain (or env `OPENSKYDIVE_API_KEY` fallback).
10. **Permissions onboarding**: check `CGPreflightScreenCaptureAccess()` / `AXIsProcessTrusted()`, show a first-run screen with buttons that open the right System Settings panes; re-check on each start.
11. **Cost meter**: rough session token count × configurable prices (optional), shown in the control bar.
12. **Docs**: README (what it is, install, configure, permissions, model recommendations, cost, safety), CONTRIBUTING, MIT LICENSE, .gitignore.
13. **CI**: `.github/workflows/build.yml` — macos-14 runner: `swift build -c release`, run `scripts/make_app.sh`, upload artifact.

## Acceptance criteria

- `swift build -c release` passes with zero errors on macOS 14 (arm64).
- `scripts/make_app.sh` produces `build/OpenSkydive.app` with Info.plist that sets `LSUIElement=true`, `NSAppleEventsUsageDescription`, `NSScreenCaptureUsageDescription`(if applicable), `NSMicrophoneUsageDescription`.
- Unit tests (`swift test`) for: action JSON parsing (fenced, array, invalid), key chord parsing, safety-confirm keyword matching, coordinate scaling (capture px → screen points, multi-monitor main display).
- README explains: BYOK provider setup (DeepSeek example), permissions, hotkey, how to stop, safety model, limitations.
- No network calls unless a session is active and the user pressed Start.
- API key never logged, never written to disk outside Keychain.

## Conventions

- Keep files small and focused; each service in its own file under `Sources/OpenSkydive/`.
- No external packages. No SwiftUI-only assumptions for the capture/input core (testable).
- Comments only where non-obvious.
- Commit after each milestone with clear messages.
