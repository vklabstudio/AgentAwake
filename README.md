<div align="center">

<img src="Resources/icon_1024.png" width="128" alt="AgentAwake icon">

# AgentAwake

**Close the lid. Your AI agents keep working.**

A tiny, native macOS app that turns off your screen and keeps your Mac awake, even with the lid closed, so Claude Code, Codex, Cursor or any long-running agent can finish the job while you walk away.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)
![Apple Silicon + Intel](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-orange)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

[**Download the latest release**](../../releases/latest)

<img src="docs/demo.gif" width="560" alt="AgentAwake demo">

</div>

---

## Why

You start a big agent task. It needs 40 minutes. You want to close the laptop and go.

macOS puts the Mac to sleep the moment the lid closes, and your agent dies mid-task. Tools like `caffeinate` stop idle sleep, but they **don't** stop lid-close sleep. AgentAwake does, with one click, and puts everything back with one more.

## Features

- **Agent Mode**: screen off, Mac stays awake with the lid closed
- **Slide to start**: an iOS-style slider, so you never switch it on by accident
- **Back to Normal**: restores your normal sleep settings
- **Shut Down**: restores sleep settings first, then shuts down cleanly
- **Status at a glance**: shows whether Agent Mode is on right now
- **Smart tips**: warns you when you're on battery, plus a Tips window (⌘T) with best practices
- **Confirm before anything happens**: no accidental shutdowns
- **Native and tiny**: SwiftUI, Liquid Glass on macOS 26, under 1 MB, no background process, no network access

## A closer look

<table>
<tr>
<td align="center"><img src="docs/card-slide.png" width="260"><br><b>Slide to start</b></td>
<td align="center"><img src="docs/card-tips.png" width="260"><br><b>Tips (⌘T)</b></td>
<td align="center"><img src="docs/card-about.png" width="260"><br><b>About</b></td>
</tr>
</table>

## How it works

```mermaid
flowchart TD
    A([Open AgentAwake]) --> B{Choose an action}
    B -->|Agent Mode| C[Slide to start panel]
    C -->|Slide all the way| D[macOS password prompt]
    D --> E["pmset -a disablesleep 1"]
    E --> F["pmset displaysleepnow<br/>screen turns off"]
    F --> G([Close the lid,<br/>agents keep running])
    B -->|Back to Normal| H[macOS password prompt]
    H --> I["pmset -a disablesleep 0"]
    I --> J([Normal sleep restored])
    B -->|Shut Down| K[Confirm alert]
    K -->|Shut Down| L["pmset -a disablesleep 0<br/>then shutdown"]
    G -. when you're back .-> H
```

AgentAwake is a thin, friendly layer over the built-in `pmset` tool. It never runs anything in the background and never stores your password: macOS asks for it in its own system dialog each time a setting changes.

## Install

1. Download `AgentAwake.zip` from [Releases](../../releases/latest) and unzip it.
2. Drag **AgentAwake.app** into your **Applications** folder.
3. The first time, **right-click the app and choose Open**, then **Open** again.
   (The app isn't notarized by Apple yet, so macOS asks once.)
4. Optional: drag it to your Dock for one-click access.

### Build from source

Needs the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/vklabstudio/AgentAwake.git
cd AgentAwake
./build.sh
open build/AgentAwake.app
```

## Usage

| You want to… | Click |
|---|---|
| Leave an agent running and close the lid | **Agent Mode** → slide to start |
| Read best practices | **Tips → Show Tips** (⌘T) |
| Get your normal Mac back | **Back to Normal** |
| Turn the Mac off and leave it clean | **Shut Down** |

> [!WARNING]
> In Agent Mode the Mac stays fully on with the lid closed. Keep it on a desk with airflow, **not in a bag**, or it can get very hot. Always choose **Back to Normal** when you're done.

## FAQ

**I restarted while Agent Mode was on. Is sleep still off?**
Yes, the setting survives a restart. Open AgentAwake and choose **Back to Normal**. (Shut Down from inside the app resets it for you.)

**Does it work with Claude Code, Codex, Cursor, scripts, downloads, renders…?**
Yes. It keeps the whole Mac awake, so anything that's running keeps running.

**Why does it ask for my password?**
Changing lid-close sleep needs admin rights. The prompt is the standard macOS one; AgentAwake never sees or saves it.

**How do I uninstall it?**
Choose **Back to Normal** once, then drag the app to the Trash. Nothing else is left behind.

## Contributing

Ideas, bug reports and pull requests are very welcome. Good first ideas:

- Menu bar mode
- Auto return to normal after a timer
- Notify when the agent's terminal goes quiet
- Battery guard: back to normal below a set battery level
- Localization (Tamil, Hindi, Spanish…)

Open an issue to talk about it first, or just send a PR.

## License

[MIT](LICENSE). Free to use, change and share.
