# AeroSpace — tiling window manager, replacing Amethyst on the MVP host.
#
# The bindings follow erkik-mac-2's Amethyst setup (`defaults read
# com.amethyst.Amethyst`): mod1 = option+shift, mod2 = control+option+shift.
# AeroSpace is a different kind of window manager, so parity is partial. Every
# place where it is approximate or missing is marked "PARITY:" below.
#
# Needs Accessibility permission for AeroSpace (System Settings > Privacy &
# Security). AeroSpace does not use macOS Spaces at all, it has its own
# workspaces, so Mission Control's "Switch to Desktop N" shortcuts are not used.
{
  config,
  lib,
  ...
}: let
  # Persistent workspaces, named after the key that selects them. "10" would sort
  # before "2" in AeroSpace's alphabetical next/prev, so the tenth is "0".
  workspaces = ["1" "2" "3" "4" "5" "6" "7" "8" "9" "0"];

  # cmd-N focuses a workspace; ctrl-alt-shift-N moves the window there
  # (Amethyst: throw-space-N).
  workspaceBindings = lib.listToAttrs (lib.concatMap (w: [
      {
        name = "cmd-${w}";
        value = "workspace ${w}";
      }
      {
        name = "ctrl-alt-shift-${w}";
        value = "move-node-to-workspace ${w}";
      }
    ])
    workspaces);

  # Amethyst focus-screen-N / throw-screen-N keys: w e r q g = screens 1-5.
  # PARITY: AeroSpace numbers monitors left to right; Amethyst by macOS order.
  screenKeys = {
    w = "1";
    e = "2";
    r = "3";
    q = "4";
    g = "5";
  };
  screenBindings = lib.listToAttrs (lib.concatMap (k: [
    {
      name = "alt-shift-${k}";
      value = "focus-monitor ${screenKeys.${k}}";
    }
    {
      name = "ctrl-alt-shift-${k}";
      value = "move-node-to-monitor ${screenKeys.${k}}";
    }
  ]) (lib.attrNames screenKeys));
in {
  programs.aerospace = {
    enable = true;
    # Started by launchd (see home-manager's aerospace module) instead of by
    # AeroSpace's own start-at-login.
    launchd.enable = true;

    settings = {
      # PARITY: Amethyst has six layouts (two-pane, fullscreen, column, bsp,
      # middle-wide, 4column-left). AeroSpace has tiles and accordion, each
      # horizontal or vertical, plus fullscreen and floating, and no "main pane".
      default-root-container-layout = "tiles";
      default-root-container-orientation = "auto";
      accordion-padding = 30;

      # Amethyst: restore-layouts-on-launch on -> persist the workspaces.
      persistent-workspaces = workspaces;

      automatically-unhide-macos-hidden-apps = false;
      enable-normalization-flatten-containers = true;
      enable-normalization-opposite-orientation-for-nested-containers = true;
      key-mapping.preset = "qwerty";

      # Amethyst: mouse-follows-focus on, focus-follows-mouse off.
      on-focused-monitor-changed = ["move-mouse monitor-lazy-center"];
      on-focus-changed = ["move-mouse window-lazy-center"];

      # Amethyst: margin 4, top padding 35 for the (hidden) menu bar, where
      # sketchybar is drawn, and padding off on the built-in display.
      # PARITY: Amethyst's "smart window margins" (no gap with a single window)
      # has no equivalent; gaps stay on.
      gaps = {
        inner = {
          horizontal = 4;
          vertical = 4;
        };
        outer = {
          left = 4;
          right = 4;
          bottom = 4;
          top = [{monitor.built-in = 4;} 35];
        };
      };

      # Reaches sketchybar and the nix/brew tools from AeroSpace's `exec`.
      exec.inherit-env-vars = true;
      exec.env-vars.PATH = "${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:\${PATH}";

      # Tells sketchybar which workspace is focused (the plugin is
      # sketchybar-aerospace/plugins/aerospace.sh).
      exec-on-workspace-change = [
        "/bin/bash"
        "-c"
        "sketchybar --trigger aerospace_workspace_change FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE"
      ];

      # Amethyst: floating-is-blacklist, with System Settings in the list.
      # PARITY: float-small-windows (< 500 px) cannot be expressed; AeroSpace has
      # no window-size condition. Float the occasional offender by app-id here.
      on-window-detected = [
        {
          "if".app-id = "com.apple.systempreferences";
          run = "layout floating";
        }
      ];

      mode.main.binding =
        {
          # --- mod1: option+shift ---------------------------------------------
          # cycle-layout. PARITY: cycles AeroSpace's four tree layouts.
          alt-shift-space = "layout h_tiles v_tiles h_accordion v_accordion";
          # select tall / wide / fullscreen / column layout.
          alt-shift-a = "layout h_tiles"; # tall ~ side by side
          alt-shift-s = "layout v_tiles"; # wide ~ stacked
          alt-shift-d = "fullscreen";
          alt-shift-f = "layout h_accordion"; # column ~ accordion
          # shrink-main / expand-main. PARITY: there is no main pane; this resizes
          # the focused window along its container. 50 px ~ Amethyst's 5 % step.
          alt-shift-h = "resize smart -50";
          alt-shift-l = "resize smart +50";
          # focus-ccw / focus-cw
          alt-shift-j = "focus --boundaries-action wrap-around-the-workspace dfs-prev";
          alt-shift-k = "focus --boundaries-action wrap-around-the-workspace dfs-next";
          # toggle-float
          alt-shift-t = "layout floating tiling";
          # reevaluate-windows. PARITY: closest is rebuilding a flat tree.
          alt-shift-z = ["flatten-workspace-tree" "balance-sizes"];
          # focus-screen-ccw / cw
          alt-shift-p = "focus-monitor --wrap-around prev";
          alt-shift-n = "focus-monitor --wrap-around next";

          # PARITY, no AeroSpace equivalent, left unbound:
          #   alt-shift-comma / period  increase / decrease main-pane window count
          #   alt-shift-m / return      focus-main / swap-main
          #   alt-shift-i               display-current-layout HUD
          #   ctrl-alt-shift-z          relaunch-amethyst
          #   ctrl-alt-shift-x          toggle-focus-follows-mouse
          #   ctrl-alt-shift-t          toggle-tiling (AeroSpace's `enable toggle`
          #                             would also turn off every hotkey here)

          # --- mod2: control+option+shift -------------------------------------
          # cycle-layout-backward
          ctrl-alt-shift-space = "layout h_tiles v_accordion h_accordion v_tiles";
          # swap-ccw / swap-cw
          ctrl-alt-shift-j = "swap --wrap-around dfs-prev";
          ctrl-alt-shift-k = "swap --wrap-around dfs-next";
          # swap-screen-ccw / swap-screen-cw
          ctrl-alt-shift-h = "move-node-to-monitor --wrap-around prev";
          ctrl-alt-shift-l = "move-node-to-monitor --wrap-around next";
          # throw-space-left / right
          ctrl-alt-shift-left = "move-node-to-workspace --wrap-around prev";
          ctrl-alt-shift-right = "move-node-to-workspace --wrap-around next";
        }
        // workspaceBindings
        // screenBindings;
    };
  };
}
