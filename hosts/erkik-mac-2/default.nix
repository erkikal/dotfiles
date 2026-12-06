# Host: erkik-mac-2
# Composition root — wires the darwin modules, home-manager and nix-homebrew,
# and sets host-specific identity (platform, primary user, state version).
{
  inputs,
  lib,
  ...
}: {
  imports = [
    ../../modules/darwin
    inputs.home-manager.darwinModules.home-manager
    inputs.nix-homebrew.darwinModules.nix-homebrew
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.primaryUser = "erkik";
  system.stateVersion = 6;
  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

  users.users.erkik.home = "/Users/erkik";

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = {inherit inputs;};
    # Identity lives here rather than in modules/home/core.nix, so another host
    # can reuse the modules. It is a separate definition from the module import
    # (mkMerge, not a wrapper module) so the module order, and with it the
    # generated closure, stays exactly what it was.
    users.erkik = lib.mkMerge [
      (import ../../modules/home)
      {
        home = {
          username = "erkik";
          homeDirectory = "/Users/erkik";
          stateVersion = "25.05"; # Please read the comment in home-manager before changing.
        };
      }
    ];
    sharedModules = [
      inputs.sofka.homeManagerModules.sofka
    ];
  };

  nix-homebrew = {
    enable = true;
    enableRosetta = true;
    user = "erkik";
    autoMigrate = true;
  };
}
