# Rex (https://www.superlogical.com/rex): config, shell integration and the
# Claude Code pieces, all in one place.
#
# The `rex` binary lives in Rex's app bundle, not the Nix store, and is added to
# PATH by the REX_BIN_DIR snippet in modules/darwin/nix.nix. Everything below
# that touches `rex` is therefore a no-op outside Rex panes.
{
  inputs,
  lib,
  pkgs,
  ...
}: let
  restoreClaude = inputs.rex-restore-claude;

  # rex-restore-claude's SessionStart hook needs jq, which a hook's PATH may lack.
  restoreHook = pkgs.writeShellScript "rex-restore-claude-hook" ''
    export PATH=${lib.makeBinPath [pkgs.jq]}:$PATH
    exec ${pkgs.bash}/bin/bash ${restoreClaude}/scripts/claude-session-start.sh
  '';
in {
  # --- Rex config -----------------------------------------------------------

  # Keybindings and custom actions live in ./init.lua, linked as a store
  # symlink: edit it here and rebuild. Validate the file with `rex config check`
  # and the result with `rex keymap`. The "Restore Claude Session" action is
  # loaded by the appended `dofile`, which needs the flake input's store path.
  xdg.configFile."rex/init.lua".text =
    builtins.readFile ./init.lua
    + ''

      -- "Restore Claude Session" palette action (rex-restore-claude).
      dofile("${restoreClaude}/rex/restore.lua")
    '';

  # --- Shell (zsh) ----------------------------------------------------------

  programs.zsh.initContent = lib.mkAfter ''
    # Completion: generated from the binary, cached, and regenerated when the
    # binary is newer (keeps the ~55 ms generation off most shell starts).
    if (( $+commands[rex] )); then
      _rex_comp="''${XDG_CACHE_HOME:-$HOME/.cache}/zsh/_rex"
      if [[ ! -s $_rex_comp || ''${commands[rex]:A} -nt $_rex_comp ]]; then
        mkdir -p "''${_rex_comp:h}"
        rex completion zsh --autostart=false >| "$_rex_comp" 2>/dev/null || rm -f "$_rex_comp"
      fi
      [[ -s $_rex_comp ]] && source "$_rex_comp"
      unset _rex_comp
    fi

    # Working directory: Rex starts new tabs and splits in the directory the
    # focused program last reported with OSC 7, and injects no shell integration
    # of its own. macOS's /etc/zshrc_Apple_Terminal emits it only under
    # Apple_Terminal (TERM_PROGRAM is `rex` here), so without this every new tab
    # or split opens in $HOME. precmd covers a new shell and every cd.
    if [[ $TERM_PROGRAM == rex ]]; then
      _rex_report_cwd() {
        # %-encode everything outside the URL-safe set.
        emulate -L zsh -o extendedglob
        local LC_ALL=C
        printf '\e]7;file://%s%s\a' "''${HOST}" "''${PWD//(#m)[^A-Za-z0-9\/._~-]/%''${(l:2::0:)$(( [##16] #MATCH ))}}"
      }
      autoload -Uz add-zsh-hook
      add-zsh-hook precmd _rex_report_cwd
    fi

    # rex-restore-claude: after a Rex server restart, put the pane's saved
    # `claude --resume <id>` on the prompt (unrun).
    source ${restoreClaude}/shell/rex-restore-claude.zsh
  '';

  # --- Claude Code ----------------------------------------------------------

  programs.claude-code = {
    settings.hooks.SessionStart = [
      # Records `claude --resume <session_id>` per $REX_BLOCK for the snippet
      # above (upstream ships this as a plugin, which Nix cannot install).
      {
        hooks = [
          {
            type = "command";
            command = "${restoreHook}";
            timeout = 5;
          }
        ];
      }
      # Rex's own integration: tells the agent at session start which Rex
      # session and terminal it runs in. `rex skill setup` would write this
      # (same command and timeout) but cannot, as settings.json is a read-only
      # store symlink. Session naming stays off, as in a fresh setup; `|| true`
      # keeps the hook silent when `rex` is not on PATH.
      {
        hooks = [
          {
            type = "command";
            command = "/bin/sh -c 'rex __internal session-start --agent claude --feature-session-naming=false 2>/dev/null || true'";
            timeout = 5;
          }
        ];
      }
    ];

    # The skill is a stub that defers to `rex __internal skill`, so the guide
    # always matches the installed Rex. Same text `rex skill setup` writes,
    # including the rex-stub marker Rex uses to recognise its own install.
    skills.rex = ''
      ---
      name: rex
      description: Use the rex CLI to manage Rex sessions, open tabs, arrange panes, run commands, inspect terminal output, and control connected Rex apps.
      metadata:
        rex-stub: "2"
      ---
      <!-- Installed by "rex skill setup". Remove it with "rex skill remove". -->

      Run `rex __internal skill` and follow the guide it prints. The guide comes from
      the installed Rex CLI, so it describes the commands available in that version.

      If the command fails, the installed Rex version predates the guide. Start with
      `rex whoami --json`, then use `rex --help` and `rex COMMAND --help`.
    '';

    # Rex community MCP: Rex docs, changelog and Beta Discord discussions. Behind
    # Discord OAuth, so authenticate once with `/mcp` inside Claude Code. Named
    # "superlogical" rather than "rex" per upstream, to avoid clashing with Rex
    # skills, instructions and the CLI.
    # https://www.superlogical.com/rex/docs/beta/community-mcp
    mcpServers.superlogical = {
      type = "http";
      url = "https://www.superlogical.com/rex/community-mcp";
    };
  };
}
