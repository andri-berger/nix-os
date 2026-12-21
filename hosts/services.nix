# System services shared by every host: network, sound, keyboard, USB drives.
{ pkgs, ... }:
{
  # Packages (all via services.*): networkmanager, pipewire, keyd, udisks2,
  # and per user (Home Manager) udiskie

  # Network: NetworkManager (Wi-Fi, VPNs; `nmtui` or your desktop's applet).
  networking.networkmanager.enable = true;

  # Sound: PipeWire, also serving PulseAudio and ALSA apps.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true; # realtime priority for audio
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Keyboard remapping (keyd), for all keyboards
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
      # Alternative layout from your old default_1.conf:
      #   main: leftcontrol = capslock; capslock = overload(control, esc);
      #         leftmeta = rightalt; rightalt = overload(nav, leftmeta)
      #   layer "nav:M" (nav with Meta held): h/j/k/l = left/down/up/right
    };
  };

  # USB drives: udisks2 does the mounting, udiskie (per user) automates it.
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
