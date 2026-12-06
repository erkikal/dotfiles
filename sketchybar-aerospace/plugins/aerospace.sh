#!/usr/bin/env sh

# Highlight a workspace item when AeroSpace has that workspace focused.
# Triggered by `aerospace_workspace_change` (see exec-on-workspace-change in
# modules/home/aerospace.nix); $1 is the workspace this item stands for.
# FOCUSED_WORKSPACE is passed with the event; the initial run, when the bar
# loads, asks AeroSpace directly.

focused="${FOCUSED_WORKSPACE:-$(aerospace list-workspaces --focused 2>/dev/null)}"

if [ "$1" = "$focused" ]; then
  sketchybar --set "$NAME" icon.highlight=on
else
  sketchybar --set "$NAME" icon.highlight=off
fi
