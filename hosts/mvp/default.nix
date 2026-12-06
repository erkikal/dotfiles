# Host: MVP second machine (name and user are placeholders set in flake.nix).
# A cherry-picked subset of erkik-mac-2: zsh, neovim, AeroSpace (not Amethyst),
# sketchybar, kanata and jankyborders. Everything else is deliberately absent.
{
  inputs,
  host,
  ...
}: {
  imports = [
    ../../modules/darwin/nix.nix
    ../../modules/darwin/system-defaults.nix
    ../../modules/darwin/homebrew-mvp.nix
    # The launchd services; not mission-control-spaces, AeroSpace has its own.
    ../../modules/darwin/kanata.nix
    ../../modules/darwin/sketchybar.nix
    inputs.home-manager.darwinModules.home-manager
    inputs.nix-homebrew.darwinModules.nix-homebrew
  ];

  nixpkgs.hostPlatform = host.system;
  system.primaryUser = host.userName;
  system.stateVersion = 6;
  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

  users.users.${host.userName}.home = "/Users/${host.userName}";

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = {inherit inputs;};
    users.${host.userName} = {
      imports = [../../modules/home/mvp.nix];
      home = {
        username = host.userName;
        homeDirectory = "/Users/${host.userName}";
        stateVersion = "25.05"; # Please read the comment in home-manager before changing.
      };
    };
  };

  nix-homebrew = {
    enable = true;
    # Rosetta only exists on Apple Silicon.
    enableRosetta = host.system == "aarch64-darwin";
    user = host.userName;
    autoMigrate = true;
  };
}
