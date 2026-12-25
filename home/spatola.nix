{ config, lib, pkgs, ... }:

{
  home.username = "spatola";
  home.homeDirectory = "/home/spatola";
  
  imports = [
    ./common.nix
  ];

  home.packages = [ pkgs.llama-cpp ];

  # The user profile takes precedence over the pinned system launchers.
  systemd.user.services.update-desktop-assistants = {
    Unit.Description = "Install or update ChatGPT and Claude Desktop";
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "update-desktop-assistants" ''
        set -eu
        export PATH=/run/current-system/sw/bin
        sourceFlake=github:numtide/llm-agents.nix
        installed=$(nix profile list --json)
        status=0
        for app in chatgpt claude-desktop; do
          if ${pkgs.jq}/bin/jq -e --arg app "$app" '.elements | has($app)' <<< "$installed" >/dev/null; then
            nix profile upgrade --refresh "$app" || status=1
          else
            nix profile add --refresh "$sourceFlake#$app" || status=1
          fi
        done
        exit "$status"
      '';
    };
  };

  systemd.user.timers.update-desktop-assistants = {
    Unit.Description = "Check for ChatGPT and Claude Desktop updates daily";
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "10m";
      OnStartupSec = "5m";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # Keep the other desktop associations managed by GNOME.
  home.activation.defaultBrowser = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for mime in x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml; do
      run env XDG_DATA_DIRS="/run/current-system/sw/share" \
        ${pkgs.glib.bin}/bin/gio mime "$mime" brave-browser.desktop
    done
  '';
}
