# dotfiles

My macOS configuration, built with [nix-darwin](https://github.com/nix-darwin/nix-darwin)
and [home-manager](https://github.com/nix-community/home-manager). Two hosts:
`erkik-mac-2` (the full setup, with Amethyst) and an MVP host with a subset of it
and AeroSpace instead of Amethyst (see [MVP host](#mvp-host)).

Almost everything is declared in Nix. Neovim comes from
[nixvim](https://github.com/nix-community/nixvim), GUI apps and many CLI tools
from Homebrew (declared, not installed by hand), and secrets decrypted in-shell
with [sops](https://github.com/getsops/sops).

## Prerequisites

- The [Nix package manager](https://nixos.org/download/)
- An age key at `~/.config/sops/age/keys.txt`, for the encrypted files under
  `secrets/`. Without it the config still builds, but the Claude Code gateway
  variables stay unset and the Jira/Confluence/GitLab MCP servers fail to start.

## Usage

```bash
git clone https://github.com/erkikal/dotfiles.git ~/github/dotfiles
cd ~/github/dotfiles
```

The hostname in `flake.nix` has to match the machine. Check it with
`scutil --get LocalHostName`.

First build, before the config is installed:

```bash
sudo nix run nix-darwin#darwin-rebuild -- switch --flake .#erkik-mac-2
```

Afterwards:

```bash
sudo darwin-rebuild switch --flake .#erkik-mac-2
```

or use the aliases the config itself defines: `nos` to dry-run and `nosa` to
switch (both `nh darwin switch`, which handles `sudo` itself), `ndiff` to see
what changed.

## MVP host

A cherry-picked second host: zsh (with starship, atuin, zoxide, carapace, bat,
yazi, fastfetch, git), neovim, jankyborders, sketchybar, kanata, and
[AeroSpace](https://github.com/nikitabobko/AeroSpace) in place of Amethyst. No
Claude, Rex, Ghostty or secrets, and only a few Homebrew casks (see
`modules/darwin/homebrew-mvp.nix`).

The host is `Oppuss-MacBook-Air`, user `oppus`, set in the `mvp` block at the top
of `flake.nix`. `hostName` must equal `scutil --get LocalHostName` on that
machine, and `system` (`aarch64-darwin` for Apple Silicon, `uname -m` says
`arm64`) should be checked there. `hosts/mvp/` is named after the role, not the
machine. Then:

```bash
sudo nix run nix-darwin#darwin-rebuild -- switch --flake .#Oppuss-MacBook-Air
```

By hand afterwards: grant AeroSpace Accessibility access (System Settings >
Privacy & Security); follow steps 1, 2 and 4 of [Fresh machine](#fresh-machine)
for kanata (the Karabiner driver and Input Monitoring) and skip step 3, since
AeroSpace has its own workspaces instead of Mission Control desktops. The
keyboard names in `kanata/kanata.kbd` are `erkik-mac-2`'s, so adjust them. The
Homebrew `cleanup` is `none` here, so nothing already installed is removed.
AeroSpace bindings follow the Amethyst ones (`modules/home/aerospace.nix`, with
every gap in parity marked `PARITY:`); `cmd-1`..`cmd-0` focus workspaces 1-10 and
`ctrl-alt-shift-1`..`0` move a window there.

## Layout

| Path | What |
|---|---|
| `flake.nix` | Inputs, the `erkik-mac-2` configuration and the MVP host (with its placeholders) |
| `hosts/erkik-mac-2/`, `hosts/mvp/` | Composition roots — wire the modules, set host identity |
| `modules/darwin/` | System level: nix settings, Homebrew, macOS defaults, fonts |
| `modules/home/` | Home-manager modules, one per app or feature; a directory where a module ships files of its own (`rex/`, `neovim/`) |
| `modules/home/neovim/` | The nixvim config, split by concern |
| `secrets/` | sops-encrypted secrets, one file per purpose; any `secrets/*.yaml` is covered by `.sops.yaml` |
| `sketchybar-aerospace/` | The MVP host's sketchybar rc and workspace plugin (it clicks `aerospace workspace N`); the rest comes from `sketchybar/` |
| `kanata/`, `sketchybar/` | The only raw configs left — no home-manager module covers them, so `modules/home/dotfile-links.nix` links them into `~/.config`. Their launchd services are declared in `modules/darwin/kanata.nix` and `sketchybar.nix` |

Everything else an app needs is generated from its module, so
`~/.config/<app>` is a symlink into the Nix store. Edit the module, not the
generated file.

## Fresh machine

The first `switch` (see Usage) installs the Homebrew formulae and casks, links
the configs and loads the launchd services for kanata and sketchybar. A few
things cannot be declared, because macOS wants a person to approve them. Do
these once, in order. `<name>` is the hostname used with `--flake .#<name>`.

### 1. Install the Karabiner driver

kanata needs `Karabiner-DriverKit-VirtualHIDDevice` for its virtual keyboard. It
is a signed `.pkg` with a system extension, so Nix cannot install it. The
version below is the one this config was last verified with.

```bash
curl -L -o /tmp/karabiner-driver.pkg \
  https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases/download/v6.5.0/Karabiner-DriverKit-VirtualHIDDevice-6.5.0.pkg
sudo installer -pkg /tmp/karabiner-driver.pkg -target /
open "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
```

In that pane, under **Driver Extensions**, allow the Karabiner driver. Then:

```bash
systemextensionsctl list | grep -i karabiner     # wants: [activated enabled]
```

The `com.example.karabiner-vhidmanager` daemon calls `activate` at boot, so
this approval only has to happen once.

### 2. Grant the privacy permissions

macOS stores these per binary, outside the config. Each command opens the right
pane; use **+** and press Cmd+Shift+G to paste a path.

| Pane | Add | Why |
|---|---|---|
| Input Monitoring | `/opt/homebrew/bin/kanata` | remapping keys |
| Accessibility | the sketchybar binary | clicking a space indicator sends Cmd+N |
| Automation | allow sketchybar to control Spotify (prompted on first use) | the now-playing item |

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"
readlink -f "$(command -v sketchybar)"     # path to add under Accessibility
```

sketchybar comes from nixpkgs, so its path changes with every version bump.
After an update that moves it, remove the old entry and add the new one.

### 3. Create the desktops

The Cmd+1 to Cmd+7 "Switch to Desktop" shortcuts are enabled by the config
(`modules/home/mission-control-spaces.nix`), but the desktops themselves must
exist. In Mission Control, add Desktops until there are seven.

### 4. Restart the services and check

```bash
sudo launchctl kickstart -k system/com.example.kanata
launchctl kickstart -k "gui/$(id -u)/org.nixos.sketchybar"

sudo launchctl print system/com.example.kanata | grep -E "state|pid"
tail -n 20 /Library/Logs/Kanata/kanata.err.log
pgrep -l sketchybar
```

kanata only grabs the keyboards named under `macos-dev-names-include` in
`kanata/kanata.kbd`. On another machine, list the names with
`sudo kanata --list` and edit that block.

### What stays manual, and why

| Step | Why it is not in Nix |
|---|---|
| Karabiner driver install and approval | signed `.pkg` plus a system extension that needs a human click |
| Privacy permissions | macOS stores them in a SIP-protected database |
| Creating the desktops | no supported way to script Mission Control |
| `macos-temp-tool` (sketchybar plugin) | a committed arm64 binary, so Apple Silicon only |

