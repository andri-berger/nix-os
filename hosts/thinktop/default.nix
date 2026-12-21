# thinktop: stationary desktop PC.
{ hostname, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../default.nix # NixOS internals
    ../user.nix # you + Home Manager
    ../services.nix # network, sound, keyboard, USB drives
    # Apps + external modules
    # ../../modules/browsers.nix
    # ../../modules/theme.nix
    # ../../modules/mango.nix
    # ../../secrets/backup.nix # agenix, restic, syncthing
  ];

  networking.hostName = hostname;

  # Monitors for Mango (only works with ../../modules/mango.nix imported).
  # Get the names with `wlr-randr`; without a rule each screen uses its
  # preferred mode.
  # home-manager.sharedModules = [
  #   {
  #     wayland.windowManager.mango.settings.monitor_rule = [
  #       "name:^DP-1$,width:2560,height:1440,refresh:144,scale:1"
  #     ];
  #   }
  # ];

  # Desktop bits (examples, enable as needed)
  # hardware.graphics.enable = true;
  # services.openssh.enable = true;

  # Set to the NixOS version you first install with; never change it afterwards.
  system.stateVersion = "26.11";
}
