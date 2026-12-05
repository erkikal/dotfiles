# kanata keyboard remapper: the root launchd daemons it needs.
#
# kanata itself comes from Homebrew (modules/darwin/homebrew.nix) and reads
# ~/.config/kanata/kanata.kbd, linked from this repo by home/dotfile-links.nix.
# On macOS it drives a virtual keyboard from Karabiner-DriverKit-VirtualHIDDevice,
# so two more daemons run beside it.
#
# Not declarable here, because it is a signed .pkg whose system extension macOS
# has to approve: the driver itself. See "Fresh machine" in the README.
# services.karabiner-elements is deliberately not used: it also starts
# Karabiner-Elements' own grabber, which would fight kanata for the keyboard.
#
# The labels are the ones the hand-written plists used, so the first switch takes
# those files over in place (nix-darwin diffs, unloads and reloads) instead of
# leaving a second kanata running beside them.
{config, ...}: let
  home = config.users.users.${config.system.primaryUser}.home;
  driver = "/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice";
in {
  # launchd opens the log files itself and does not create their directory.
  system.activationScripts.preActivation.text = ''
    mkdir -p /Library/Logs/Kanata
  '';

  launchd.daemons = {
    kanata.serviceConfig = {
      Label = "com.example.kanata";
      ProgramArguments = [
        "/opt/homebrew/bin/kanata"
        "-c"
        "${home}/.config/kanata/kanata.kbd"
        "--nodelay"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "/Library/Logs/Kanata/kanata.out.log";
      StandardErrorPath = "/Library/Logs/Kanata/kanata.err.log";
      ProcessType = "Interactive";
    };

    karabiner-vhiddaemon.serviceConfig = {
      Label = "com.example.karabiner-vhiddaemon";
      ProgramArguments = [
        "${driver}/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon"
      ];
      RunAtLoad = true;
      KeepAlive = true;
    };

    # Blocks until the system extension is approved, then exits.
    karabiner-vhidmanager.serviceConfig = {
      Label = "com.example.karabiner-vhidmanager";
      ProgramArguments = [
        "/Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager"
        "activate"
      ];
      RunAtLoad = true;
    };
  };
}
