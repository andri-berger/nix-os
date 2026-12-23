{
  config,
  lib,
  pkgs,
  ...
}:
let
  # WLAN credentials (agenix, see secrets/backup.nix). Turns itself on once
  # secrets/wifi.age exists (`agenix -e wifi.age`), one variable per line:
  #   HOME_SSID=...
  #   HOME_PSK=...
  wifi = ../secrets/wifi.age;
  wifiEnabled = builtins.pathExists wifi;
in
{

  networking.networkmanager.enable = true;

  # WLAN profiles, so a fresh install connects without nmtui/nmcli.
  # SSID and password come from the decrypted secret at boot, never the Nix store.
  # Another network: add a profile with its own variables in wifi.age.
  age.secrets.wifi = lib.mkIf wifiEnabled { file = wifi; };
  networking.networkmanager.ensureProfiles = lib.mkIf wifiEnabled {
    environmentFiles = [ config.age.secrets.wifi.path ];
    profiles.home = {
      connection = {
        id = "home";
        type = "wifi";
      };
      wifi = {
        mode = "infrastructure";
        ssid = "$HOME_SSID";
      };
      wifi-security = {
        key-mgmt = "wpa-psk";
        psk = "$HOME_PSK";
      };
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
  };
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          leftcontrol = "overload(nav, enter)";
          capslock = "overload(control, esc)";
          leftmeta = "rightalt";
          rightalt = "leftmeta";
        };
        nav = {
          h = "left";
          j = "down";
          k = "up";
          l = "right";
        };
      };
    };
  };

  services.udisks2.enable = true;
  home-manager.sharedModules = [
    {
      # Mounted under /run/media/<you>/<label>. Before unplugging: `udiskie-umount -a`.
      services.udiskie = {
        enable = true;
        automount = true;
        notify = true; # mako popup on mount/unmount
        tray = "never"; # no bar/tray yet
        settings = {
          program_options = {
            file_manager = "xdg-open"; # what "open" does
            # udiskie passes the folder as a separate argument; Ghostty wants
            # --working-directory=<dir>, hence this tiny wrapper. +new-window opens
            # it in the Ghostty service, like Super+Y (see modules/mango.nix).
            terminal = "${pkgs.writeShellScript "ghostty-in-dir" ''exec ghostty +new-window --working-directory="$1"''}";
          };
          # device_config = [
          #   { id_uuid = "XXXX-XXXX"; ignore = true; } # never touch this disk
          #   { id_type = "crypto_LUKS"; automount = false; } # ask before unlocking
          # ];
        };
      };
    }
  ];
}
