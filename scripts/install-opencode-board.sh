#!/usr/bin/env bash
set -euo pipefail

repo=mclean25/opencode-board
checkout="$HOME/dev/opencode-board"
if [[ ! -d "$checkout/.git" ]]; then
  command -v gh >/dev/null || brew install gh
  if ! gh repo view "$repo" --json name >/dev/null 2>&1; then
    echo "Board skipped: sign in to GitHub with access to $repo, then rerun this script." >&2
    exit 1
  fi
  mkdir -p "$HOME/dev"
  gh repo clone "$repo" "$checkout"
fi

case "$(git -C "$checkout" remote get-url origin)" in
  "https://github.com/$repo"|"https://github.com/$repo.git"|"git@github.com:$repo.git") ;;
  *) echo "Unexpected repository at $checkout; skipping Board." >&2; exit 1 ;;
esac

cd "$checkout/packages/plugin"
if [[ ! -f node_modules/.package-lock.json || package-lock.json -nt node_modules/.package-lock.json ]]; then
  npm ci --ignore-scripts --no-audit --no-fund
fi
node scripts/install.mjs
if [[ ! -r "$HOME/.config/opencode-board/access.json" ]]; then
  echo "Provision the Board Access service token separately (see $checkout/README.md)."
fi
