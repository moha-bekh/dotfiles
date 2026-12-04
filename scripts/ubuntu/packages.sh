#!/usr/bin/env bash
# Ubuntu server (VPS): the CLI tools from the other scripts/<os>/packages.sh,
# with apt, plus GitHub releases for what apt lacks or ships too old. Nothing
# desktop: no terminal emulator, editor GUI, fonts, clipboard or wallpaper —
# the Nerd Font and the clipboard (OSC 52) come from the machine you ssh from.
# Makes zsh the login shell and joins the tailnet. Safe to re-run.
#
#   ~/dotfiles/scripts/ubuntu/packages.sh
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"

# --- apt ---------------------------------------------------------------------
# Packages this release doesn't have are skipped, and picked up by the
# fallbacks below.

PACKAGES=(
  git git-delta git-lfs gh # config/git/.gitconfig pipes `git add -p` through delta
  tmux
  bc gawk # tokyo-night-tmux
  neovim tree-sitter-cli
  ripgrep fd-find # LazyVim pickers
  nodejs npm      # mason.nvim installs some LSPs through npm, Codex CLI too
  build-essential unzip # nvim-treesitter compiles parsers, mason unpacks LSPs
  btop fastfetch starship fzf
  # yazi's previewers (yazi itself comes from GitHub below)
  7zip jq poppler-utils file
  # used by config/shell/*.sh
  zsh zoxide eza bat zsh-autosuggestions zsh-syntax-highlighting
  curl wget gnupg ca-certificates locales
  ncurses-term # terminfo for xterm-ghostty, kitty... so ssh from them works
)

export DEBIAN_FRONTEND=noninteractive
log "apt: updating"
sudo -E apt-get update -qq

AVAIL=() SKIPPED=()
for p in "${PACKAGES[@]}"; do
  if apt-cache show "$p" >/dev/null 2>&1; then AVAIL+=("$p"); else SKIPPED+=("$p"); fi
done
[ "${#SKIPPED[@]}" -eq 0 ] || warn "not in apt, skipped: ${SKIPPED[*]}"

log "apt: installing ${#AVAIL[@]} packages"
sudo -E apt-get install -y -qq --no-install-recommends "${AVAIL[@]}" >/dev/null

# Debian renames these binaries to avoid clashes with older packages.
command -v fd >/dev/null || ! command -v fdfind >/dev/null || sudo ln -sf "$(command -v fdfind)" /usr/local/bin/fd
command -v bat >/dev/null || ! command -v batcat >/dev/null || sudo ln -sf "$(command -v batcat)" /usr/local/bin/bat

git lfs install --skip-repo >/dev/null

# --- fallbacks: GitHub releases ----------------------------------------------
# Installed in /usr/local/bin, which comes before /usr/bin in PATH, so they win
# over an older apt package.

case "$(uname -m)" in
  aarch64 | arm64) A=aarch64 D=arm64 ;;
  x86_64) A=x86_64 D=amd64 ;;
  *) warn "unsupported architecture: $(uname -m)"; exit 1 ;;
esac

# version_ge <have> <want>
version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | sed -n '1p')" = "$2" ]; }

# release_url <owner/repo> <regex matching the asset name>
release_url() {
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" |
    jq -r '.assets[].browser_download_url' | grep -E "$2" | sed -n '1p'
}

# from_release <owner/repo> <asset regex> <binary>...
from_release() {
  local repo="$1" regex="$2" url tmp bin
  shift 2
  url="$(release_url "$repo" "$regex")"
  [ -n "$url" ] || { warn "no release asset matching $regex in $repo"; return 1; }
  tmp="$(mktemp -d)"
  curl -fsSL "$url" -o "$tmp/asset"
  mkdir "$tmp/x"
  case "$url" in
    *.zip) unzip -q "$tmp/asset" -d "$tmp/x" ;;
    *.tar.gz | *.tgz) tar -xzf "$tmp/asset" -C "$tmp/x" ;;
    *.gz) gunzip -c "$tmp/asset" >"$tmp/x/$1" ;;
    *) warn "unsupported release archive: $url"; rm -rf "$tmp"; return 1 ;;
  esac
  for bin in "$@"; do
    sudo install -m 755 "$(find "$tmp/x" -type f -name "$bin" | sed -n '1p')" "/usr/local/bin/$bin"
    echo "  installed $bin from $repo"
  done
  rm -rf "$tmp"
}

log "fallbacks: checking for missing or outdated tools"

# LazyVim needs nvim 0.11+. nvim needs its runtime/ next to the binary: unpack
# the whole tree in /opt/nvim.
NVIM_VERSION="$(nvim --version 2>/dev/null | sed -n '1p' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || echo 0)"
if ! version_ge "$NVIM_VERSION" 0.11.0; then
  url="$(release_url neovim/neovim "nvim-linux-${A/aarch64/arm64}\.tar\.gz$")"
  tmp="$(mktemp -d)"
  curl -fsSL "$url" -o "$tmp/nvim.tar.gz"
  sudo rm -rf /opt/nvim && sudo mkdir -p /opt/nvim
  sudo tar -xz -C /opt/nvim --strip-components=1 -f "$tmp/nvim.tar.gz"
  rm -rf "$tmp"
  sudo ln -sf /opt/nvim/bin/nvim /usr/local/bin/nvim
  echo "  installed nvim from neovim/neovim (had $NVIM_VERSION)"
fi

# `fzf --zsh` (config/shell/zsh.sh) needs fzf 0.48+
FZF_VERSION="$(fzf --version 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+(\.[0-9]+)?' || echo 0)"
version_ge "$FZF_VERSION" 0.48 || from_release junegunn/fzf "linux_${D}\.tar\.gz$" fzf

command -v starship >/dev/null || from_release starship/starship "starship-${A}-unknown-linux-musl\.tar\.gz$" starship
command -v zoxide >/dev/null || from_release ajeetdsouza/zoxide "${A}-unknown-linux-musl\.tar\.gz$" zoxide
command -v eza >/dev/null || from_release eza-community/eza "eza_${A}-unknown-linux-gnu\.tar\.gz$" eza
command -v yazi >/dev/null || from_release sxyazi/yazi "yazi-${A}-unknown-linux-gnu\.zip$" yazi ya
command -v delta >/dev/null || from_release dandavison/delta "${A}-unknown-linux-gnu\.tar\.gz$" delta
command -v fastfetch >/dev/null || from_release fastfetch-cli/fastfetch "fastfetch-linux-${D/arm64/aarch64}\.tar\.gz$" fastfetch
command -v tree-sitter >/dev/null || from_release tree-sitter/tree-sitter "tree-sitter-linux-${A/aarch64/arm64}\.gz$" tree-sitter

# --- locale ------------------------------------------------------------------
# With LANG=C, starship, eza and tmux icons render as "????".

if ! locale -a 2>/dev/null | grep -qi '^en_US\.utf-\?8$'; then
  log "locale: generating en_US.UTF-8"
  sudo sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
  sudo locale-gen en_US.UTF-8 >/dev/null
fi
grep -q '^LANG=' /etc/default/locale 2>/dev/null || sudo update-locale LANG=en_US.UTF-8

# --- zsh as the login shell --------------------------------------------------

if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$(command -v zsh)" ]; then
  log "zsh: making it the login shell"
  sudo usermod -s "$(command -v zsh)" "$USER"
fi

# --- tailscale ---------------------------------------------------------------
# Joins the tailnet with Tailscale SSH on, so `ssh <user>@<hostname>` works from
# any device on the tailnet. sshd is left as is, so the public SSH access keeps
# working. The first run prints a login URL and waits until it's approved.

if ! command -v tailscale >/dev/null; then
  log "tailscale: installing"
  curl -fsSL https://tailscale.com/install.sh | sh
fi
sudo systemctl enable --now tailscaled
if tailscale status >/dev/null 2>&1; then
  log "tailscale: already logged in"
else
  log "tailscale: logging in (open the URL below)"
  sudo tailscale up --ssh || warn "tailscale up failed — run 'sudo tailscale up --ssh' by hand"
fi

# --- claude code -------------------------------------------------------------

if command -v claude >/dev/null || [ -x "$HOME/.local/bin/claude" ]; then
  log "claude: already installed"
else
  log "claude: installing Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code install failed — see https://claude.com/claude-code"
fi

# --- Codex CLI ---------------------------------------------------------------
# Install for this user; the shared shell config adds ~/.local/bin to PATH.

if command -v codex >/dev/null || [ -x "$HOME/.local/bin/codex" ]; then
  log "codex: already installed"
else
  log "codex: installing Codex CLI"
  npm install --global --prefix "$HOME/.local" @openai/codex || warn "Codex install failed — see https://developers.openai.com/codex/cli"
fi
