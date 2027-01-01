#!/usr/bin/env bash

echo "Installing Homebrew..."
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi
echo "Finished installing Homebrew"

echo "Updating Homebrew..."
# Make sure we’re using the latest Homebrew.
brew update
brew upgrade
echo "Finshed updating Homebrew..."

echo "Installing Homebrew packages..."
# Installs Brew
brew install node
brew install git
brew install git-lfs fnm starship zsh-autosuggestions zsh-syntax-highlighting
brew install neovim lazygit ripgrep
brew install oven-sh/bun/bun
if [[ ! -d "$HOME/zsh-defer" ]]; then
    git clone https://github.com/romkatv/zsh-defer.git "$HOME/zsh-defer"
fi
if command -v bun >/dev/null; then
    mkdir -p "$HOME/.bun"
    SHELL=/bin/zsh bun completions zsh > "$HOME/.bun/_bun"
fi
brew install koekeishiya/formulae/yabai
brew install koekeishiya/formulae/skhd

echo "Homebrew casks..."
# Installs Casks

brew install pnpm

brew install --cask 1password
brew install --cask raycast
brew install --cask tinycast && bash scripts/setup-tinycast.sh
brew install --cask iterm2
brew install --cask wezterm font-jetbrains-mono-nerd-font
brew install --cask rex-app
brew install --cask opencode-desktop
brew install --cask anomalyco/tap/hex
brew install --cask marta
brew install --cask slack
brew install --cask spotify
brew install --cask visual-studio-code
brew install --cask google-chrome
brew install --cask cleanshot
brew install --cask zoom
brew install --cask linear
brew install --cask notion
brew install --cask microsoft-excel
brew install --cask microsoft-outlook
brew install --cask scroll-reverser
brew install --cask thaw
brew install meetingbar

# Remove outdated versions from the cellar.
brew cleanup

echo "Done with Homebrew"
