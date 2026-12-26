{ pkgs, ... }:
{

  networking.networkmanager.enable = true;
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    alsa.support32Bit = true;
    alsa.enable = true;
    pulse.enable = true;
    enable = true;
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
      services.udiskie = {
        enable = true;
        automount = true;
        notify = false;
        tray = "never";
        settings = {
          program_options = {
            file_manager = "xdg-open"; # what "open" does
            # udiskie passes the folder as a separate argument; Ghostty wants
            # --working-directory=<dir>, hence this tiny wrapper. +new-window opens
            # it in the Ghostty service, like Super+Y (see modules/mango.nix).
            terminal = "${pkgs.writeShellScript "ghostty-in-dir" ''exec ghostty +new-window --working-directory="$1"''}";
          };
        };
      };
    }
  ];
}
