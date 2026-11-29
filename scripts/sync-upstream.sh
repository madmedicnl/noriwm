#!/bin/sh
# Rebase noriwm onto the latest niri main, then run the local test suite.
# Usage: scripts/sync-upstream.sh [branch]   (default: main)
set -eu

cd "$(dirname "$0")/.."

BRANCH="${1:-main}"

if [ "$(git branch --show-current)" != "$BRANCH" ]; then
    git switch "$BRANCH"
fi

if ! git remote get-url upstream >/dev/null 2>&1; then
    git remote add upstream https://github.com/niri-wm/niri.git
fi

git fetch upstream --tags

echo "Rebasing $BRANCH onto $(git rev-parse --short upstream/main)"
git rebase upstream/main

# Upstream formatting uses nightly rustfmt options. Stable rustfmt reports
# spurious import-order differences, so only enforce this when nightly is present.
if command -v rustup >/dev/null 2>&1 && rustup toolchain list 2>/dev/null | grep -q '^nightly'; then
    echo "Formatting check (nightly rustfmt)"
    cargo +nightly fmt --all -- --check
else
    echo "Skipping rustfmt check: nightly toolchain/rustfmt not installed"
fi

echo "Config tests"
cargo test -p niri-config

echo "niri library tests"
cargo test -p niri --lib

echo "Rebase complete. Review the diff and test a real session before pushing."
