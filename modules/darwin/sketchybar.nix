# sketchybar: the bar itself, run as a launch agent from nixpkgs.
#
# It used to be Homebrew's, started with `brew services start sketchybar`, which
# is state no config declares. The nixpkgs build is the same version, and the
# service module starts it with the user's PATH plus the package, so the plugin
# scripts can call `sketchybar`. The config is deliberately not passed to the
# module: it is the raw repo directory linked into ~/.config/sketchybar by
# home/dotfile-links.nix, which sketchybar finds on its own, and its
# `$CONFIG_DIR/plugins/...` paths only work from there.
#
# macOS ties the Accessibility grant (space_focus.sh sends keystrokes) and the
# Spotify Automation grant to the binary's path, which now lives in the Nix
# store. A sketchybar update therefore asks for them again; see the README.
{config, ...}: let
  home = config.users.users.${config.system.primaryUser}.home;
  legacy = "${home}/Library/LaunchAgents/sh.brew.sketchybar.plist";
in {
  services.sketchybar.enable = true;

  # One-time migration, a no-op once Homebrew's agent is gone: two agents would
  # leave the Nix one failing on every retry, as JankyBorders did (see
  # homebrew.nix). Runs before the launchd step so the old bar is stopped first.
  system.activationScripts.preActivation.text = ''
    if [ -f '${legacy}' ]; then
      echo "removing Homebrew's sketchybar launch agent" >&2
      launchctl asuser "$(id -u -- ${config.system.primaryUser})" \
        sudo --user=${config.system.primaryUser} -- launchctl unload '${legacy}' || true
      rm -f '${legacy}'
    fi
  '';
}
