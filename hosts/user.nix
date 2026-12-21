# Your user, the same on every host: system account + Home Manager.
{ inputs, pkgs, ... }:
let
  username = "admin-0";
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  # Packages: zsh (login shell; its config is in modules/cli.nix)
  programs.zsh.enable = true; # system part: /etc/shells, completions for system tools

  users.users.${username} = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel" # sudo
      "networkmanager"
    ];
    # On a fresh install, set a first password (change it with `passwd`):
    # initialPassword = "changeme";
    # openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAA..." ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    extraSpecialArgs = { inherit inputs; };
    users.${username} = {
      imports = [
        ../modules/cli.nix # shell (zsh + starship) and command-line tools
        ../modules/viewers.nix # terminal, video, PDF, images, wallpaper
        ../modules/yazi.nix # file manager
        ../modules/neovim.nix # editor (your Lua in modules/nvim/)
      ];
      # Keep in sync with system.stateVersion when first installed; don't bump later.
      home.stateVersion = "26.11";
    };
  };
}
