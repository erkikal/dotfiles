#!/usr/bin/env sh

# Focus a Mission Control space by number, for the space indicators' click_script.
#
# Amethyst (unlike yabai, which this config used to assume) ships no CLI, so
# there is nothing to ask directly. macOS's own "switch to Desktop N" shortcuts
# are Cmd+N on this machine, so synthesize that keystroke via System Events.
#
# The key codes are not sequential and are not worth deriving: 5 and 6 are
# swapped and 7 jumps, matching the number row's actual hardware layout. These
# mirror the `parameters` in com.apple.symbolichotkeys entries 118-124.
#
# Only spaces 1-7 have a shortcut enabled in System Settings > Keyboard >
# Keyboard Shortcuts > Mission Control. 8-10 are undefined, so clicking those
# indicators deliberately does nothing — sending an unbound keystroke would
# otherwise leak a plain Cmd+8 into the focused app. Enable them there to make
# the remaining indicators clickable, and extend the case below to match.
#
# Requires Accessibility permission for sketchybar (System Settings > Privacy &
# Security > Accessibility), since it drives another process's input.

case "$1" in
  1) key=18 ;;
  2) key=19 ;;
  3) key=20 ;;
  4) key=21 ;;
  5) key=23 ;;
  6) key=22 ;;
  7) key=26 ;;
  *) exit 0 ;;
esac

osascript -e "tell application \"System Events\" to key code $key using command down" 2>/dev/null
