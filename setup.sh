#!/usr/bin/env bash

#shellcheck source=brew.sh
source brew.sh

# Create symlinks for dotfiles
#shellcheck source=link-dotfiles.sh
source link-dotfiles.sh

# Optional private plugin; authentication may still be pending on a new Mac.
bash scripts/install-opencode-board.sh || echo "Retry with: bash scripts/install-opencode-board.sh" >&2
