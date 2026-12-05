# Zsh: options, init, aliases and custom functions.
{lib, ...}: {
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    # historySubstringSearch.enable = true;
    history = {
      size = 10000;
    };

    initContent = lib.mkMerge [
      ''
        if [ -e "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh" ]; then
          . "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh"
        fi

        [[ -f $(brew --prefix switch)/switch.sh ]]; INSTALLATION_PATH=$(brew --prefix switch) && source $INSTALLATION_PATH/switch.sh

        # keybinding
        bindkey "^[[1;5D" backward-word
        bindkey "^[[1;5C" forward-word
        # bindkey "^[[A" history-search-backward
        # bindkey "^[[B" history-search-forward
        bindkey "^A" beginning-of-line
        bindkey "^E" end-of-line
        bindkey "^[[3~" delete-char
        bindkey "^W" backward-kill-word
        bindkey " " magic-space

        # Set suffix aliases
        alias -s -- txt=nvim
        alias -s -- nix=nvim
        alias -s -- yml=nvim
        alias -s -- yaml=nvim
      ''

      # After atuin's init, which exec's into its PTY proxy: the outer shell is
      # replaced there and the proxied shell re-reads this file, so running
      # fastfetch earlier prints it twice.
      (lib.mkAfter ''
        fastfetch -c examples/8
      '')
    ];

    shellAliases = {
      reload = "source ~/.zshrc";
      hist = "history 1 | less";
      ".." = "cd ..";
      "..." = "cd ../..";
      "...." = "cd ../../..";
      "....." = "cd ../../../..";
      "......" = "cd ../../../../..";
      ybssh = "ssh-add -s /usr/local/lib/libykcs11.dylib";

      # Local additions, never part of the upstream kubectl plugin: they were
      # added to the vendored copy in 3e2d4e1, so they have to live here now
      # that the plugin comes from pkgs.oh-my-zsh. Loaded at order 1100, after
      # the plugin at 900, so they win regardless.
      kg = "kubectl get";
      kd = "kubectl describe";

      # Indent clipboard with space, so if pasted to shell (bash/zsh), it doesn't get saved in history file
      repaste = "pbpaste | sed -e \"s/^/ /\" | pbcopy";

      # Nix commands
      nos = "nh darwin switch --dry";
      nosa = "nh darwin switch";
      ndiff = "nvd diff /run/current-system/nix/var/nix/profiles/system";

      ngc = "nh clean all --keep-since 7d --keep 10";
      ngcd = "nh clean all --dry --keep-since 7d --keep 10";

      l = "eza -lafF --color=auto --icons=auto";
      ll = "eza -laF --group-directories-first --color=auto";
      lt = "eza --tree --level=2 --long --icons --git";

      v = "nvim";
      # No `vim = "nvim"`: nixvim's vimAlias already installs a `vim` that is
      # nvim, so the alias would only shadow it with the same thing. `vi` comes
      # from viAlias for the same reason.
      sv = "sudo nvim";

      cat = "bat";

      cls = "clear && fastfetch -c examples/8";

      # confirm before overwriting something
      cp = "cp -i";
      mv = "mv -i";
      rm = "rm -i";

      # easier to read disk
      df = "df -h"; # human-readable sizes

      # Improve common commands
      mkdir = "mkdir -p";

      # BetterDisplay input switching
      # -n --namelike
      # 15 - DP1 - PC
      # 16 - DP2
      # 17 - HDMI1
      # 18 - HDMI2 - Mac
      pcdp = "betterdisplaycli set -n=\"mi monitor\" -vcp=inputSelect -ddc=15";
      # Can not take over if other source is active
      # macdp = "betterdisplaycli set -n=\"mi monitor\" -vcp=inputSelect -ddc=18";
    };

    shellGlobalAliases = {
      NE = "2>/dev/null";
      NO = ">/dev/null";
      NUL = ">/dev/null 2>&1";

      C = "| pbcopy";

      EF = "2>&1 | tee";
    };

    siteFunctions = {
      # mkdir and cd into it
      "mkcd" = ''
        mkdir -p -- "$1" && cd -P -- "$1"
      '';

      # Show every local network interface that is up and has an IPv4 address
      "ip-addr" = ''
        for i in $(ifconfig -lu); do
          if ifconfig $i | grep -q "inet "; then
            ifconfig $i
          fi
        done
      '';

      # Set AWS_PROFILE environment variable
      "aws-profile" = ''
        aws-profile() {
          compdef _aws_profile aws-profile

          if [ -f $HOME/.aws/config ]; then
            if [ -z "$1" ]; then
              if [ -z "$AWS_PROFILE" ]; then
                echo "No AWS profile is currently selected."
              else
                echo "Currently selected AWS profile is $AWS_PROFILE"
              fi
            else
              local profiles=$(aws configure list-profiles)
              local profile=$(echo "$profiles" | grep -w "$1")
              if [[ -n $profile ]]; then
                echo "Setting AWS_PROFILE to $1"
                export AWS_PROFILE=$1
              else
                echo "Profile $1 not found in $HOME/.aws/config"
              fi
            fi
          else
            echo "404: $HOME/.aws/config not found."
          fi
        }
      '';

      "_aws_profiles" = ''
        _aws_profiles() {
          if [ -f $HOME/.aws/config ]; then
            local -a profiles
            profiles=($(aws configure list-profiles))
            _describe 'aws profiles' profiles
          fi
        }
      '';

      # Define completion for aws-profile
      "_aws_profile" = ''
        _aws_profile() {
          _arguments '1: :_aws_profiles'
        }
      '';

      "nmap_table" = ''
        nmap_table() {
          emulate -L zsh
          local target="$1"
          local outfile="''${2:-hosts.md}"

          if [[ -z "$target" ]]; then
            print -u2 "Usage: nmap_table <target> [outfile]"
            print -u2 "Example: nmap_table 192.168.1.0/24 hosts.md"
            return 1
          fi

          if ! command -v nmap >/dev/null 2>&1; then
            print -u2 "Error: nmap is not installed or not in PATH."
            return 1
          fi

          nmap -sn "$target" 2>&1 | tee >(
            {
              echo "| Hostname | IP Address |"
              echo "| -------- | ---------- |"
              grep "Nmap scan report for" | awk '{
                if (match($0, /\(([0-9.]+)\)/)) {
                  ip = substr($0, RSTART+1, RLENGTH-2)
                  host = $0
                  sub(/Nmap scan report for /, "", host)
                  sub(/ \(.*\)/, "", host)
                } else {
                  ip = $NF
                  host = "-"
                }
                printf "| %s | %s |\n", host, ip
              }'
            } > "$outfile"
          )

          local nmap_status=''${pipestatus[1]}

          if (( nmap_status != 0 )); then
          print -u2 "Error: nmap exited with status $nmap_status. Table may be incomplete."
          return $nmap_status
          fi

          if [[ ! -s "$outfile" ]]; then
          print -u2 "Warning: $outfile is empty — no hosts found or parsing failed."
          return 1
          fi

          print "Markdown table saved to $outfile"
        }
      '';
    };
  };
}
