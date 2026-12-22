# thinktop: stationary desktop PC.
{ hostname, lib, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../default.nix
    ../user.nix
    ../services.nix
    ../../modules/browsers.nix
    ../../modules/theme.nix
    ../../modules/mango.nix
    # ../../secrets/backup.nix # agenix, restic, syncthing
  ];

  networking.hostName = hostname;

  # Monitors for Mango (only works with ../../modules/mango.nix imported).
  # Get the names with `wlr-randr`; without a rule each screen uses its
  # preferred mode.
  home-manager.sharedModules = [
    {
      wayland.windowManager.mango.settings.monitor_rule = [
        "name:^HDMI-A-[12]$,width:1920,height:1080,refresh:60,scale:1.33"
      ];
    }
  ];
  
  boot.kernelParams = [
    "video=HDMI-A-1:1920x1200@60"
    "video=HDMI-A-2:1920x1200@60"
  ];

  # Workspaces 1-5 on the left screen, 6-10 on the right (Super+1..0).
  mango.workspaces = {
    HDMI-A-1 = lib.range 1 5;
    HDMI-A-2 = lib.range 6 10;
  };

  # Desktop bits (examples, enable as needed)
  # hardware.graphics.enable = true;
  # services.openssh.enable = true;

  # Set to the NixOS version you first install with; never change it afterwards.
  system.stateVersion = "26.11";
}
