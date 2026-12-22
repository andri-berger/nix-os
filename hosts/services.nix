{ pkgs, ... }:
{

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
        notify = true; # mako popup on mount/unmount
        tray = "never"; # no bar/tray yet
        settings = {
          program_options = {
            file_manager = "xdg-open"; # what "open" does
            # udiskie passes the folder as a separate argument; Ghostty wants
            # --working-directory=<dir>, hence this tiny wrapper.
            terminal = "${pkgs.writeShellScript "ghostty-in-dir" ''exec ghostty --working-directory="$1"''}";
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
