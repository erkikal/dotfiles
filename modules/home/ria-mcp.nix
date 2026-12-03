# MCP servers for the internal Jira, Confluence and GitLab (VPN-only), as local
# stdio servers run through uvx, per the internal "Connect Jira, Confluence and
# GitLab to Claude" guide (a temporary workaround until MCP is offered
# centrally). Claude Code only; Claude Desktop is not installed here.
#
#   atlassian: https://github.com/sooperset/mcp-atlassian  (Jira + Confluence)
#   gitlab:    https://github.com/vish288/mcp-gitlab
#
# Both URLs and tokens live in secrets/ria-mcp.yaml, with the same reasoning as
# claude.nix: settings are generated into the world-readable Nix store, and the
# internal hostnames and the Personal Access Tokens must not end up there. Each
# server is therefore started through a launcher that decrypts the values when
# Claude Code spawns it and exports them only into that process.
#
# Keys expected in secrets/ria-mcp.yaml:
#   jira_url, jira_token, confluence_url, confluence_token,
#   gitlab_url, gitlab_token
# Edit with `sops secrets/ria-mcp.yaml`, then restart Claude Code (MCP servers
# are only spawned at startup). Tokens are per-user PATs: give GitLab a
# `read_api` token, and a short expiry on all three.
{pkgs, ...}: let
  secretFile = ../../secrets/ria-mcp.yaml;

  # Start both servers with writes disabled; flip to false once reading works.
  readOnly = "true";

  # `exec` keeps the stdio pipes of the MCP protocol on the server itself, and a
  # failed decrypt aborts before uvx starts rather than launching a server that
  # would only report a confusing auth error.
  launcher = name: exports: server:
    pkgs.writeShellScript "mcp-${name}" ''
      key="$HOME/.config/sops/age/keys.txt"
      [ -r "$key" ] || { echo "mcp-${name}: no age key at $key" >&2; exit 1; }
      get() {
        SOPS_AGE_KEY_FILE="$key" ${pkgs.sops}/bin/sops -d --extract "[\"$1\"]" ${secretFile}
      }
      ${builtins.concatStringsSep "\n" (map (e: ''
          export ${e.var}="$(get ${e.key})" || exit 1
          [ -n "''$${e.var}" ] || { echo "mcp-${name}: empty ${e.key}" >&2; exit 1; }
        '')
        exports)}
      exec ${pkgs.uv}/bin/uvx ${server}
    '';

  atlassian = launcher "atlassian" [
    {var = "JIRA_URL"; key = "jira_url";}
    {var = "JIRA_PERSONAL_TOKEN"; key = "jira_token";}
    {var = "CONFLUENCE_URL"; key = "confluence_url";}
    {var = "CONFLUENCE_PERSONAL_TOKEN"; key = "confluence_token";}
  ] "mcp-atlassian";

  gitlab = launcher "gitlab" [
    {var = "GITLAB_URL"; key = "gitlab_url";}
    {var = "GITLAB_TOKEN"; key = "gitlab_token";}
  ] "mcp-gitlab";
in {
  programs.claude-code.mcpServers = {
    atlassian = {
      type = "stdio";
      command = "${atlassian}";
      env.READ_ONLY_MODE = readOnly;
    };
    gitlab = {
      type = "stdio";
      command = "${gitlab}";
      env.MCP_READ_ONLY = readOnly;
    };
  };
}
