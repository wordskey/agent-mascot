#!/bin/bash
set -euo pipefail
mkdir -p "$HOME/.agent-mascot"
swiftc "$(dirname "$0")/Sources/AgentMascot/main.swift" -o "$HOME/.agent-mascot/AgentMascot"
echo "Installed. Add idle.png and working.mp4 to ~/.agent-mascot, then run: ~/.agent-mascot/AgentMascot"
