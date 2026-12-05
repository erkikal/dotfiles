# Aggregates all system-level (nix-darwin) modules.
{...}: {
  imports = [
    ./nix.nix
    ./homebrew.nix
    ./kanata.nix
    ./sketchybar.nix
    ./system-defaults.nix
  ];
}
