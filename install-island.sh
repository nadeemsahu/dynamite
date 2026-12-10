#!/usr/bin/env bash
# Dynamite Island installer — island only, for existing dotfiles.
# Copies the Quickshell island + fonts. Does NOT touch hyprland.conf;
# you add the exec-once line yourself (printed at the end).
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"

mkdir -p ~/.config/quickshell ~/.local/share/fonts

if [ -e ~/.config/quickshell/dynamite ]; then
    echo "Backing up ~/.config/quickshell/dynamite -> ~/.config/quickshell/dynamite.bak"
    rm -rf ~/.config/quickshell/dynamite.bak
    mv ~/.config/quickshell/dynamite ~/.config/quickshell/dynamite.bak
fi

cp -r "$SRC/quickshell/dynamite" ~/.config/quickshell/dynamite
if [ -f ~/.config/quickshell/dynamite.bak/settings.json ] && [ ! -f ~/.config/quickshell/dynamite/settings.json ]; then
    cp ~/.config/quickshell/dynamite.bak/settings.json ~/.config/quickshell/dynamite/settings.json
    echo "Preserved existing settings.json"
fi
cp "$SRC/fonts/"*.ttf ~/.local/share/fonts/

if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f ~/.local/share/fonts >/dev/null 2>&1 || true
fi

echo "Done. Installed:"
echo "  ~/.config/quickshell/dynamite/"
echo "  ~/.local/share/fonts/ (Material Symbols Rounded + Inter)"
echo
echo "Add this ONE line to your existing ~/.config/hypr/hyprland.conf:"
echo "  exec-once = quickshell -c dynamite"
echo
echo "Then reload Hyprland. Click the island to open the control center."
