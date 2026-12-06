#!/bin/bash
set -euo pipefail
if [ "$(uname -s)" != "Linux" ] || ! grep -qx 'ID=debian' /etc/os-release; then
    echo "chezmoi scripts target Debian only; skipping on this system." >&2
    exit 1
fi
export PATH="$HOME/bin:$HOME/.local/bin:$HOME/.pixi/bin:$PATH"
has_systemd() { [ -d /run/systemd/system ]; }
