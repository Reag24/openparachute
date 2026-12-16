# OpenSkydive

An open-source, bring-your-own-key (BYOK) desktop agent for macOS, in the spirit
of OpenAI's Skydive: type a goal, watch it operate your screen live, and see a
small on-screen overlay as it works.

Built in pure Swift (macOS 14+, Apple Silicon), with no third-party
dependencies and no Xcode project required.

> **Safety first.** This software moves your mouse, clicks, and types. It
> captures your screen while a session is active. Only run it on a machine and
> account you control, and never leave it unattended during a session.

## What it does

- **Menu-bar app** (`LSUIElement`) with Start/Stop, Settings, and Quit.
- **Global hotkey** `⌥ Space` toggles a session.
- **Floating control bar** — type a goal and press Start.
- **Screen capture** via ScreenCaptureKit at up to 4 fps, downscaled to ~1280 px
  wide JPEG, only while a session is active.
- **Agent loop** — sends the latest screenshot to an OpenAI-compatible
  `POST {baseURL}/chat/completions` endpoint and executes the returned action
  (move / click / double-click / drag / scroll / type / key chords).
- **Overlay** — a click-through bubble showing progress plus red annotation
  boxes where the agent is acting.
- **Permissions onboarding** — first-run screen linking to the Screen Recording
  and Accessibility panes.

## Install

Requires macOS 14+.

```sh
git clone https://github.com/Reag24/openskydive.git
cd openskydive
./scripts/build.sh          # build the binary and run unit tests
./scripts/make_app.sh       # produce build/OpenSkydive.app
open build/OpenSkydive.app
```

The build script uses `swiftc` directly, so it works with Command Line Tools
alone. On machines with a full Xcode toolchain, `swift build -c release` also
works via `Package.swift`.

## Permissions

On first launch you'll be prompted to grant two permissions:

1. **Screen Recording** — required for ScreenCaptureKit to see the screen.
2. **Accessibility** — required for `CGEvent` input injection (mouse/keyboard).

Open System Settings > Privacy & Security and enable both for OpenSkydive, then
re-check in the onboarding window.

## Configure a provider (BYOK)

OpenSkydive talks to any OpenAI-compatible chat-completions endpoint. Open
**Settings** and pick a preset or enter a custom base URL.

### DeepSeek example

1. Get an API key from <https://platform.deepseek.com>.
2. In OpenSkydive Settings, choose **DeepSeek**, which fills in:
   - Base URL: `https://api.deepseek.com`
   - Model: `deepseek-chat`
3. Paste your API key and press **Save**.

Your API key is stored in the **macOS Keychain** and never written to disk. As a
fallback you may set the `OPENSKYDIVE_API_KEY` environment variable. Non-secret
settings are stored in `~/.openskydive.json`.

Other presets: **OpenAI**, **OpenRouter**, or **Custom** (any compatible
endpoint).

## Usage

1. Click the menu-bar icon or press `⌥ Space`.
2. Type a goal into the floating bar and press **Start** (or Enter).
3. Watch the overlay as the agent acts.
4. **Stop** at any time with the Stop button.

### How to stop

- Click **Stop** in the control bar (or menu bar).
- Press **Esc** twice.
- Move the physical mouse — it aborts the current action stream.

The loop also stops after the configured max steps (default 40) or 10 minutes.

## Model recommendations

- **DeepSeek `deepseek-chat`** — cheap and capable; good default.
- **OpenAI `gpt-4o`** — strong vision + tool use.
- **OpenRouter** — pick any model with a single key.

Vision-capable models are required: the agent works from screenshots. Some
providers expose a separate vision model — use the "Vision model" override if
needed.

## Cost

Rough session token count is shown in the control bar once you set per-1K-token
prices in Settings. Prices are estimates only.

## Safety model

Before any action containing a risky keyword (`delete`, `send`, `submit`,
`purchase`, `pay`, `confirm`, `erase`, `format`, `uninstall`, `logout`, `quit`)
is executed, OpenSkydive shows a confirmation dialog. You can disable this in
Settings, but it's on by default. There is no sandbox — the agent can take real,
irreversible actions on your machine.

## Limitations

- macOS-only (ScreenCaptureKit + CGEvent), Apple Silicon and Intel.
- The agent can be wrong; always review the confirmation dialog for risky actions.
- Audio/voice input is not implemented in v0.1 (text input always works).
- No network calls are made unless a session is active and you pressed Start.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md). License: [MIT](LICENSE).
