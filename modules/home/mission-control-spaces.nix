# Mission Control "Switch to Desktop N" shortcuts (Cmd+1 .. Cmd+7).
#
# sketchybar/plugins/space_focus.sh focuses a space by synthesising these
# keystrokes, so the shortcuts have to be enabled, and macOS ships them off.
# Only 1-7 exist: 8-10 have no symbolic hotkey, which is why clicking those
# indicators does nothing.
#
# The entries are merged into com.apple.symbolichotkeys one at a time with
# `-dict-add`. `system.defaults.CustomUserPreferences` is not used because it
# writes the whole AppleSymbolicHotKeys dictionary and would wipe every other
# shortcut (Spotlight, screenshots, ...). Values mirror what is set on the
# machine now: id 118 is Desktop 1, parameters are [ascii, key code, modifier
# mask], and 1048576 is Command. The key codes are not sequential (5 and 6 are
# swapped, 7 jumps), matching the number row.
{lib, ...}: let
  shortcuts = [
    {id = 118; ascii = 49; key = 18;}
    {id = 119; ascii = 50; key = 19;}
    {id = 120; ascii = 51; key = 20;}
    {id = 121; ascii = 52; key = 21;}
    {id = 122; ascii = 53; key = 23;}
    {id = 123; ascii = 54; key = 22;}
    {id = 124; ascii = 55; key = 26;}
  ];

  entry = s: ''
    run /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys \
      -dict-add ${toString s.id} \
      '<dict><key>enabled</key><true/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>${toString s.ascii}</integer><integer>${toString s.key}</integer><integer>1048576</integer></array></dict></dict>'
  '';
in {
  home.activation.missionControlSpaceShortcuts = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${lib.concatMapStrings entry shortcuts}
    # Apply without logging out.
    run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  '';
}
