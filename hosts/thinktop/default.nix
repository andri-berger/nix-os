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
    ../../secrets/backup.nix
  ];

  networking.hostName = hostname;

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

  mango.workspaces = {
    HDMI-A-1 = lib.range 1 5;
    HDMI-A-2 = lib.range 6 10;
  };

  system.stateVersion = "26.11";
}
