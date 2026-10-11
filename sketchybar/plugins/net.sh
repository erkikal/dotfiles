#!/usr/bin/env sh

# Shows the current Wi-Fi network name, truncated to keep the bar compact:
# if the first word is longer than 10 characters, print its first 7 characters
# followed by "..."; otherwise print the first word, plus the first 2 characters
# of a second word if there is one.
#
# The SSID comes from `ipconfig getsummary`, not `networksetup
# -getairportnetwork`: the latter is broken on this macOS and reports "You are
# not associated with an AirPort network." even while connected, so this item
# showed a permanent N/A. The `airport` binary everyone used as the fallback has
# been removed from the system entirely. `system_profiler SPAirPortDataType`
# also works but takes ~5s, which is far too slow for an item subscribed to
# wifi_change; ipconfig answers in ~10ms.
#
# Matching " SSID" with the leading space is deliberate — it avoids the BSSID
# line, which ipconfig prints immediately above. A disconnected interface emits
# no SSID line at all, which is what drives the N/A branch below.

# Get the Wi-Fi device (en0 here, but ask rather than assume)
WI_FI_DEVICE=$(networksetup -listallhardwareports | awk '/Wi-Fi/{getline; print $2}')

# Get the current Wi-Fi network
CURRENT_NETWORK=$(ipconfig getsummary "$WI_FI_DEVICE" 2>/dev/null | awk -F' SSID : ' '/ SSID : /{print $2; exit}')

# Check whether we are associated with a network
if [ -z "$CURRENT_NETWORK" ]; then
    LABEL="N/A"
    sketchybar --set net_logo background.color=0xff3C3E4F --set net label.color=0xff1e1d2e
else
    sketchybar --set net_logo background.color=0xffE0A3AD --set net label.color=0xffECEFF4
    # Truncate the current network name if longer than 10 characters
    if [ "$(echo "$CURRENT_NETWORK" | awk '{ print length($1) }')" -gt 10 ]; then
        label=$(echo "$CURRENT_NETWORK" | awk '{ print substr($0, 1, 7) }')
        label=$(echo "$label" | sed 's/ *$//')
        LABEL="$label"...
    else
        LABEL=$(echo "$CURRENT_NETWORK" | awk '{ printf "%s", $1 }')
        # If there is a second word, print the first two characters followed by ...
        if [ "$(echo "$CURRENT_NETWORK" | awk '{ print NF }')" -gt 1 ]; then
            SECOND_WORD=$(echo "$CURRENT_NETWORK" | awk '{ printf "%s", substr($2, 1, 2) }')
            LABEL="$LABEL $SECOND_WORD..."
        fi
    fi
fi

sketchybar --set "$NAME" label="$LABEL"
