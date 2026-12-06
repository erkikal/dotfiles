# Home-manager profile for the MVP host: a cherry-picked subset of ./default.nix.
# Deliberately absent: claude, rex, herdr, ghostty, sofka, tuicr, ria-mcp, lazysql,
# btop (and the Amethyst-era dotfile-links, replaced by ./mvp-links.nix).
{...}: {
  imports = [
    ./catppuccin.nix
    ./core.nix
    ./zsh.nix
    ./zsh-plugins.nix
    ./git.nix
    ./starship.nix
    ./atuin.nix
    ./bat.nix
    ./carapace.nix
    ./yazi.nix
    ./zoxide.nix
    ./fastfetch.nix
    ./neovim
    ./jankyborders.nix
    ./aerospace.nix
    ./mvp-links.nix
  ];
}
