# Homebrew for the MVP host: what the zsh config and kanata need, plus a few apps.
# AeroSpace comes from nixpkgs, the font from fonts.packages in nix.nix.
{...}: {
  homebrew = {
    enable = true;
    brews = [
      # Used by zsh.nix aliases and the nvim/yazi setup.
      "eza"
      "fd"
      "fzf"
      "ripgrep"
      "jq"
      # zsh.nix sources `brew --prefix switch`/switch.sh.
      "danielfoehrkn/switch/switch"
      # Run by the launchd daemons in modules/darwin/kanata.nix; the config is
      # linked by modules/home/mvp-links.nix. sketchybar comes from nixpkgs, see
      # modules/darwin/sketchybar.nix.
      "kanata"
    ];
    casks = [
      "ardia"
      "mattermost"
      "vorssaint"
    ];
    taps = [
      {
        name = "danielfoehrkn/switch";
        trusted = true;
      }
    ];
    onActivation = {
      upgrade = true;
      autoUpdate = true;
      # Deliberately not "zap" as on erkik-mac-2: this module lists a handful of
      # packages, and zap would uninstall everything else already on the machine.
      cleanup = "none";
    };
  };
}
