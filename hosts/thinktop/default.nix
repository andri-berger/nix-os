# thinktop: stationary desktop PC.
{ hostname, pkgs, ... }:
let
  # Which files the startup windows open. The paths stay out of this (public)
  # repo: they are read at login from ~/.bash_files, a plain text file
  # you edit by hand (no rebuild needed), one "<window> <path>" per line:
  #   zathura-1 ~/some folder/file.pdf
  #   nvim-1 ~/some folder/file.typ
  # and the same with -2 for tag 2. Missing line, file or path: opens empty.
  startup-file = pkgs.writeShellApplication {
    name = "startup-file";
    text = ''
      list="$HOME/.bash_files"
      [ -r "$list" ] || exit 0
      while read -r window path || [ -n "$window" ]; do
        [ "$window" = "$1" ] || continue
        path="''${path/#\~\//$HOME/}"
        if [ -e "$path" ]; then echo "$path"; fi
        exit 0
      done < "$list"
    '';
  };

  # Neovim in its file's folder, through zsh so it gets your usual environment
  startup-nvim = pkgs.writeShellApplication {
    name = "startup-nvim";
    runtimeInputs = [ startup-file ];
    text = ''
      file=$(startup-file "$1")
      [ -n "$file" ] || exec zsh -ic nvim
      cd "$(dirname "$file")"
      # shellcheck disable=SC2016 # expanded by zsh, not here
      exec zsh -ic 'nvim "$1"' zsh "$file"
    '';
  };

  # Fills the tags once per login (so after a boot, but not after hibernate or
  # suspend, which keep all windows). One `place` line per window:
  #   place <monitor> <tag> <part of the app id> <command...>
  # It opens the window, waits for it, then sends it to its monitor and tag.
  startup-apps = pkgs.writeShellApplication {
    name = "startup-apps";
    runtimeInputs = [
      pkgs.jq
      pkgs.mango # mmsg
      startup-file
    ];
    text = ''
      left='^HDMI-A-1$'
      right='^HDMI-A-2$'

      # Open windows of an app as "id monitor", without the ids in $2 (a JSON list)
      windows() {
        mmsg get all-clients | jq -r --arg app "$1" --argjson old "$2" '
          .clients[] | select((.appid // "" | test($app; "i")) and (.id | IN($old[]) | not))
          | "\(.id) \(.monitor)"'
      }

      place() {
        local monitor=$1 tag=$2 app=$3 old id="" on=""
        shift 3
        old=$(mmsg get all-clients | jq -c '[.clients[].id]')
        "$@" >/dev/null 2>&1 &
        for _ in $(seq 150); do # wait up to 30 s
          sleep 0.2
          read -r id on < <(windows "$app" "$old") && break
        done
        [ -n "$id" ] || return 0 # never appeared: go on with the next one
        [[ $on =~ $monitor ]] || mmsg dispatch "tagmon,$monitor,1 client,$id"
        mmsg dispatch "tagsilent,$tag client,$id"
      }

      # Ghostty starts through systemd, which must know the session first
      for _ in $(seq 50); do
        systemctl --user is-active --quiet graphical-session.target && break
        sleep 0.2
      done

      nvim=(ghostty +new-window -e ${startup-nvim}/bin/startup-nvim)
      pdf1=$(startup-file zathura-1)
      pdf2=$(startup-file zathura-2)

      mmsg dispatch "focusmon,$left"
      place "$left" 1 zathura zathura ''${pdf1:+"$pdf1"}
      place "$left" 2 zathura zathura ''${pdf2:+"$pdf2"}
      place "$left" 3 ghostty ghostty +new-window
      place "$left" 4 ghostty ghostty +new-window
      place "$left" 5 firefox firefox
      place "$left" 6 firefox firefox-profile2

      mmsg dispatch "focusmon,$right"
      place "$right" 1 ghostty "''${nvim[@]}" nvim-1
      place "$right" 2 ghostty "''${nvim[@]}" nvim-2
      place "$right" 3 ghostty ghostty +new-window
      place "$right" 4 ghostty ghostty +new-window
      place "$right" 5 firefox firefox --new-window
      place "$right" 6 firefox firefox-profile2 --new-window
    '';
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ../default.nix
    ../user.nix
    ../services.nix
    ../../modules/browsers.nix
    ../../modules/theme.nix
    ../../modules/mango.nix
    ../../secrets/backup.nix
  ];

  networking.hostName = hostname;

  home-manager.sharedModules = [
    {
      wayland.windowManager.mango.autostart_sh = "${startup-apps}/bin/startup-apps &";
      wayland.windowManager.mango.settings = {
        monitor_rule = [
          "name:^HDMI-A-[12]$,width:1920,height:1080,refresh:60,scale:1.33"
        ];
        # By name, so each key always goes to the same screen
        # ("left"/"right" would wrap around at the edge)
        bind = [
          "SUPER,a,focusmon,^HDMI-A-1$" # left
          "SUPER,s,focusmon,^HDMI-A-2$" # right
          # Move the window there (1: it keeps its tag number)
          "SUPER,w,tagmon,^HDMI-A-1$,1" # left
          "SUPER,e,tagmon,^HDMI-A-2$,1" # right
        ];
      };
    }
  ];
  
  boot.kernelParams = [
    "video=HDMI-A-1:1920x1200@60"
    "video=HDMI-A-2:1920x1200@60"
  ];

  system.stateVersion = "26.11";
}
