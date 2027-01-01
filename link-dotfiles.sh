#!/bin/bash

echo "Creating symlinks for dotfiles to $HOME"

for f in dotfiles/\.[^.]*; do
    FILE="$(basename ${f})"
    ln -sf "$PWD/dotfiles/${FILE}" "$HOME"
done

mkdir -p "$HOME/.config/zed"

mkdir -p "$HOME/bin"

ln -sf "$PWD/dotfiles/.config/zed/keymap.json" "$HOME/.config/zed/keymap.json"
ln -sf "$PWD/dotfiles/.config/zed/settings.json" "$HOME/.config/zed/settings.json"

for f in dotfiles/bin/*; do
    [ -e "$f" ] || continue
    FILE="$(basename ${f})"
    ln -sf "$PWD/${f}" "$HOME/bin/${FILE}"
done

python3 "$PWD/scripts/link-agent-config.py"

echo "Linked dotfiles. Please restart your shell. "
