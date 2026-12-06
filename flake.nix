{
  description = "erkik nix-darwin configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    tuicr = {
      url = "github:agavra/tuicr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Claude plugin + zsh snippet + Rex action; consumed as plain files (no flake).
    rex-restore-claude = {
      url = "github:marfillaster/rex-restore-claude";
      flake = false;
    };
    # Upstream pins nixos-26.05 to keep x86_64-darwin support, which this
    # aarch64-only host does not need; following nixpkgs builds sofka against
    # the same unstable set as everything else and avoids a second nixpkgs.
    sofka = {
      url = "github:nklmilojevic/sofka";
      inputs.nixpkgs.follows = "nixpkgs";
      # Only sofka's own `nix flake check` consumes this; following it keeps a
      # third home-manager out of the lock.
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    nix-darwin,
    home-manager,
    nixvim,
    nix-homebrew,
    sofka,
    tuicr,
    rex-restore-claude,
  }: let
    # Identity of the second (MVP) host:
    #   hostName  must equal `scutil --get LocalHostName` on that machine
    #   userName  the macOS account name (home is /Users/<userName>)
    #   system    aarch64-darwin or x86_64-darwin
    # `system` is unconfirmed: check `uname -m` on the machine (arm64 means
    # aarch64-darwin). hosts/mvp/ is named after the role, not the machine.
    mvp = {
      hostName = "Oppuss-MacBook-Air";
      userName = "oppus";
      system = "aarch64-darwin";
    };
  in {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#erkik-mac-2
    darwinConfigurations."erkik-mac-2" = nix-darwin.lib.darwinSystem {
      specialArgs = {inherit inputs;};
      modules = [./hosts/erkik-mac-2];
    };

    # Cherry-picked subset: zsh, neovim, AeroSpace instead of Amethyst, sketchybar,
    # kanata, jankyborders. See hosts/mvp/default.nix.
    # $ darwin-rebuild build --flake .#<mvp.hostName>
    darwinConfigurations.${mvp.hostName} = nix-darwin.lib.darwinSystem {
      specialArgs = {
        inherit inputs;
        host = mvp;
      };
      modules = [./hosts/mvp];
    };

    # Expose the package set, including overlays, for convenience.
    darwinPackages = self.darwinConfigurations."erkik-mac-2".pkgs;
  };
}
