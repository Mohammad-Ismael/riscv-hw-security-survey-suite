#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

declare -A REPOS=(
    ["Raft"]="https://github.com/Compass-All/Raft.git"
    ["hdfi"]="https://github.com/sslab-gatech/hdfi.git"
    ["Donky"]="https://github.com/IAIK/Donky.git"
    ["JARVIS"]="https://github.com/hardware-fab/JARVIS.git"
)

for name in "${!REPOS[@]}"; do
    url="${REPOS[$name]}"
    if [ ! -d "$name" ]; then
        echo ">>> Cloning $name from $url..."
        git clone --depth 1 "$url" "$name" || echo "Warning: failed to clone $name"
    else
        echo ">>> $name already cloned."
    fi
done

echo ">>> Cloned extra verified repositories successfully!"
