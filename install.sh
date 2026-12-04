#!/usr/bin/env bash
# Fresh machine: install the packages, link the configs, apply the OS settings.
# Picks scripts/<os>/ from the OS it runs on.
#
#   ~/dotfiles/install.sh
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DIR/scripts/lib.sh"

case "$OS" in
macos)
  "$DIR/scripts/macos/packages.sh"
  "$DIR/scripts/link.sh"
  "$DIR/scripts/macos/settings.sh"
  cat <<'MSG'

Manual steps left:
  - open Karabiner-Elements and AeroSpace once, and allow them in
    System Settings > Privacy & Security (Accessibility / Input Monitoring)
  - first `nvim` launch installs the plugins and LSPs
MSG
  ;;
arch)
  "$DIR/scripts/arch/packages.sh"
  "$DIR/scripts/link.sh"
  cat <<'MSG'

Manual steps left:
  - first `nvim` launch installs the plugins and LSPs
MSG
  ;;
nixos)
  "$DIR/scripts/nixos/packages.sh"
  "$DIR/scripts/link.sh"
  cat <<'MSG'

Manual steps left:
  - system config (niri, DankMaterialShell, boot, users...) is managed in
    /etc/nixos/configuration.nix, outside this repo — not touched here
  - first `nvim` launch installs the plugins and LSPs
MSG
  ;;
42)
  "$DIR/scripts/42/packages.sh"
  "$DIR/scripts/link.sh"
  cat <<'MSG'

Manual steps left:
  - the login shell stays bash (no chsh without sudo): config/shell/bash.sh
    is hooked into ~/.bashrc, or type `zsh` for the zsh setup
  - first `nvim` launch installs the plugins and LSPs
MSG
  ;;
ubuntu)
  "$DIR/scripts/ubuntu/packages.sh"
  "$DIR/scripts/link.sh"
  cat <<'MSG'

Manual steps left:
  - log out and back in for zsh as the login shell (or 'exec zsh' now)
  - first `nvim` launch installs the plugins and LSPs
  - sign in: `gh auth login`, `claude`, `codex`
MSG
  ;;
*)
  warn "unsupported OS — only macOS, Arch, NixOS, 42 and Ubuntu (server) for now"
  exit 1
  ;;
esac
