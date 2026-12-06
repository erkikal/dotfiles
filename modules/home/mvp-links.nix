# Raw configs for the MVP host. The kanata config is shared with erkik-mac-2.
# sketchybar is not: erkik-mac-2's rc and space_focus.sh drive macOS Mission
# Control spaces, which AeroSpace does not use, so this host gets a copy of the
# same config with the workspace items swapped (see ../../sketchybar-aerospace).
{pkgs, ...}: {
  xdg.configFile = {
    "kanata".source = ../../kanata;
    "sketchybar".source = pkgs.runCommand "sketchybar-config" {} ''
      cp -r ${../../sketchybar} $out
      chmod -R u+w $out
      command rm -f $out/sketchybarrc $out/plugins/space_focus.sh
      cp ${../../sketchybar-aerospace/sketchybarrc} $out/sketchybarrc
      cp ${../../sketchybar-aerospace/plugins/aerospace.sh} $out/plugins/aerospace.sh
    '';
  };
}
