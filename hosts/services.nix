{ pkgs, ... }:
{
  # Wi-Fi is entered by hand once per install (nmtui) and survives rebuilds.
  networking.networkmanager.enable = true;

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
        notify = false; # no notification daemon installed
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
