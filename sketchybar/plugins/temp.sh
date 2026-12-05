#!/usr/bin/env sh

# CPU die temperature, averaged across the PMU tdie sensors.
#
# Use "PMU tdie", not "PMU tdev": the tdev sensors are unpopulated on this
# machine and report a -9201 sentinel, which is what made this plugin print
# "-9200.9°C" when it was first written.
#
# $CONFIG_DIR is exported by sketchybar; the tool was previously invoked via a
# relative ./plugins/ path, which only resolved if the bar happened to be
# launched from its own config directory.

sensor_output=$("$CONFIG_DIR/plugins/macos-temp-tool" -f "PMU tdie" -a | awk '{print $NF}')
LABEL="${sensor_output}°C"

sketchybar --set "$NAME" label="$LABEL"
