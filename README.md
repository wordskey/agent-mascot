# Agent Mascot

A tiny, transparent desktop mascot for AI agents on macOS.

Your agent gets a visible presence: idle animation when it is resting, a working animation when it is thinking or using tools, and a small speech bubble for status and important notifications. Click the mascot to open your agent. Drag it anywhere.

Agent Mascot is agent-agnostic: your agent, Dots, a local agent, a Telegram bot, or your own script can drive it by writing two plain-text files.

## How it works

The mascot watches `~/.agent-mascot/`:

- `stato.txt` — current status. Text containing words such as “Sto lavorando…”, “working” or “thinking” switches to the working animation and shows the text in a bubble under the mascot.
- `notifiche.txt` — write a notification; it appears in the bubble for 30 seconds.
- `idle.png` — your idle mascot image.
- `working.mp4` — your working animation video.

Example:

```bash
mkdir -p ~/.agent-mascot
echo "Sto controllando le tue mail…" > ~/.agent-mascot/stato.txt
echo "🔔 Delivery to schedule" > ~/.agent-mascot/notifiche.txt
```

## Build

```bash
swiftc Sources/AgentMascot/main.swift -o AgentMascot
./AgentMascot
```

## Roadmap

- Settings for transparency, size, and shape: round, rounded square, or no frame.
- Idle animation video (for example, your mascot playing a game).
- Configurable idle timeout: after 30 seconds without agent activity or user interaction, the mascot returns to idle/standby animation.
- Click menu with user-defined skills: check mail, daily briefing, search prices, organize files.
- Skill actions via local command, file, or webhook, so any agent can plug in.
- Windows and Linux versions.

## Bring your own mascot

Use your own character or avatar. Do not redistribute copyrighted characters you do not own.

## License

MIT
