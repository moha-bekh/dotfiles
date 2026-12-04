# dotfiles

Same config on every machine: `config/` is shared, only the install differs
per OS (`scripts/<os>/`). macOS, Arch, NixOS, the 42 school machines and Ubuntu servers — each OS has its own
packages and automation; home-manager/Nix is only used on NixOS, for
personal packages, never for cross-OS tooling.

```sh
git clone <this repo> ~/dotfiles
~/dotfiles/install.sh
```

| script                       | does                                                                 |
| ---------------------------- | -------------------------------------------------------------------- |
| `install.sh`                 | detects the OS, runs its `packages.sh`, then `link.sh` (and `settings.sh` on macOS) |
| `scripts/link.sh`            | symlinks `config/*` into `~/.config` and `~`, hooks zsh/bash, yazi, tpm, sets the wallpaper |
| `scripts/macos/packages.sh`  | installs Homebrew if missing, then the formulae and casks it lists   |
| `scripts/macos/settings.sh`  | applies macOS settings with `defaults write` (Dock...)               |
| `scripts/arch/packages.sh`   | installs the same packages with pacman, joins the tailnet (Tailscale SSH) |
| `scripts/ubuntu/packages.sh` | Ubuntu server (VPS): CLI tools via apt + GitHub releases, no desktop packages; zsh as login shell, joins the tailnet |
| `scripts/42/packages.sh`     | 42 school machines, no sudo: installs into `~/.local` from GitHub releases (binaries, zsh plugins, Nerd Font) |
| `scripts/nixos/packages.sh`  | installs the personal package list below via standalone home-manager |
| `scripts/lib.sh`             | shared helpers (`log`, `warn`, OS detection)                         |
| `scripts/orb.sh` | creates an OrbStack Linux machine (arch, debian/ubuntu, fedora) and sets it up with the same shell, tmux, nvim... (`scripts/orb.sh arch dev`) |

All are safe to re-run. Anything a symlink would replace is moved to
`*.bak-<timestamp>`.

### 42

Picked automatically when `/sgoinfre` exists (or the hostname ends in
`.42.school`). Nothing needs sudo: what the machine ships (git, tmux, nvim,
rg, bat, node, gcc...) is used as is, the rest comes from the latest GitHub
release into `~/.local/bin` (fd, fzf, starship, zoxide, eza, yazi, delta,
btop, fastfetch, gh, git-lfs, plus nvim in `~/.local/opt` if the system one
is older than 0.11). zsh-autosuggestions/syntax-highlighting are cloned into
`~/.local/share/zsh/plugins`, the font into `~/.local/share/fonts`. The login
shell stays bash (no `chsh`), so `config/shell/bash.sh` is what runs by
default; type `zsh` for the zsh setup. The home is only ~5G — keep big caches
on `/goinfre`.

### Ubuntu (server)

Picked when `/etc/os-release` says `ID=ubuntu`. Headless: no ghostty, zed,
fonts, clipboard tool or wallpaper — the Nerd Font and the clipboard (OSC 52)
come from the terminal you ssh from. apt installs what it has (names it lacks
are skipped), GitHub releases fill in the rest into `/usr/local/bin` (yazi,
plus nvim/fzf if too old). Sets `LANG=en_US.UTF-8`, makes zsh the login shell,
and joins the tailnet with Tailscale SSH (sshd is left untouched).

### NixOS

`flake.nix` + `scripts/nixos/home.nix` only manage **personal packages** —
the same role `scripts/arch/packages.sh`/`scripts/macos/packages.sh` play on
the other OSes, via standalone home-manager (no system module, no
`nixosConfigurations`). System config, the window manager (niri) and
DankMaterialShell live in `/etc/nixos/configuration.nix`, outside this repo
and untouched by it. `scripts/link.sh` still does the actual symlinking of
`config/*`, exactly as on Arch/macOS — home-manager is never used for that.

`hosts/nixos/` is a copy of `/etc/nixos`. `hosts/nixos/devctl.nix` sets up
[devctl](https://github.com/moha-bekh/devctl) (NVIDIA driver, `i2c-dev`, udev
rules, the `rgb` group, its services); to apply it:

```sh
sudo cp ~/dotfiles/hosts/nixos/{configuration,devctl}.nix /etc/nixos/
sudo nixos-rebuild switch   # then log out and back in, for the rgb group
```

## What goes where

| config/               | linked to                  |
| --------------------- | -------------------------- |
| `nvim/`               | `~/.config/nvim`           |
| `tmux/`               | `~/.config/tmux`           |
| `btop/`               | `~/.config/btop`           |
| `fastfetch/`          | `~/.config/fastfetch`      |
| `yazi/`               | `~/.config/yazi`           |
| `ghostty/`            | `~/.config/ghostty` (not on Ubuntu servers) |
| `devctl/`             | `~/.config/devctl` (Arch, NixOS) |
| `karabiner/`          | `~/.config/karabiner` (macOS) |
| `shell/`              | `~/.config/shell` (sourced from `~/.zshrc`) |
| `starship/starship.toml` | `~/.config/starship.toml` |
| `aerospace/.aerospace.toml` | `~/.aerospace.toml` (macOS) |
| `claude/settings.json` | `~/.claude/settings.json` (Claude Code) |
| `claude/statusline.sh` | `~/.claude/statusline.sh` (its status line) |
| `codex/config.toml` | `~/.codex/config.toml` (Codex CLI) |
| `git/.gitconfig`      | `~/.gitconfig`             |

To add a package, add it to every `scripts/<os>/packages.sh` (`FORMULAE`/`CASKS`
on macOS, `PACKAGES` on Arch, `home.packages` in `scripts/nixos/home.nix`, a
`from_release` line in `scripts/42/packages.sh`).
To add a macOS setting, add a `defaults write` line in `scripts/macos/settings.sh`.
To add a config, drop it in `config/` and add a `link` line in `scripts/link.sh`.

Codex CLI is installed for the user via npm on Arch/macOS and via home-manager
on NixOS. Sign in with `codex` on each machine. Its authentication, sessions
and caches remain local in `~/.codex`; only `config.toml` is linked. The
configuration also contains the current machine’s trusted project paths.
