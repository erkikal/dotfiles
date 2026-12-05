#!/usr/bin/env sh

# Wi-Fi connectivity state. Deliberately does not show the network name.
#
# macOS redacts the SSID from unprivileged userspace: `ipconfig getsummary`,
# `system_profiler SPAirPortDataType` and even the IO80211SSID property in the
# IORegistry all return a literal "<redacted>", and `networksetup
# -getairportnetwork` reports "You are not associated with an AirPort network."
# while plainly associated. Reading it needs root (`wdutil info`) or Location
# Services authorization, neither of which is worth acquiring for a status bar,
# so report whether the link is up instead of what it is attached to.
#
# Everything below is ungated and costs ~10ms: link state from ifconfig, the
# address from ipconfig, radio power from networksetup.

WI_FI_DEVICE=$(networksetup -listallhardwareports | awk '/Wi-Fi/{getline; print $2}')

POWER=$(networksetup -getairportpower "$WI_FI_DEVICE" 2>/dev/null | sed 's/.*: //')
STATUS=$(ifconfig "$WI_FI_DEVICE" 2>/dev/null | awk '/status:/{print $2}')
ADDRESS=$(ipconfig getifaddr "$WI_FI_DEVICE" 2>/dev/null)

if [ "$POWER" = "Off" ]; then
    # Radio disabled, as distinct from on-but-unassociated.
    LABEL="Off"
    CONNECTED=1
elif [ "$STATUS" = "active" ] && [ -n "$ADDRESS" ]; then
    # Associated and carrying an address. A link with no address is still
    # "Down": it means association succeeded but DHCP has not completed.
    LABEL="Up"
    CONNECTED=0
else
    LABEL="Down"
    CONNECTED=1
fi

if [ "$CONNECTED" -eq 0 ]; then
    sketchybar --set net_logo background.color=0xffE0A3AD --set net label.color=0xffECEFF4
else
    sketchybar --set net_logo background.color=0xff3C3E4F --set net label.color=0xff1e1d2e
fi

sketchybar --set "$NAME" label="$LABEL"
