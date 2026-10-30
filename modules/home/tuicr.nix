# tuicr — code review TUI with vim keybindings.
#
# Built from the flake's `tuicr` input (github:agavra/tuicr), which ships no
# home-manager module, so the package goes straight into home.packages.
{
  inputs,
  pkgs,
  ...
}: {
  home.packages = [inputs.tuicr.packages.${pkgs.stdenv.hostPlatform.system}.default];
}
