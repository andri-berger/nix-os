# thinktop: stationary desktop PC.
{ hostname, ... }:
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
          "SUPER,e,tagmon,^HDMI-A-1$,1" # left
          "SUPER,r,tagmon,^HDMI-A-2$,1" # right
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
