{ inputs, pkgs, ... }:
let
  username = "andriberger";
in
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  programs.zsh.enable = true;

  users.users.${username} = {
    description = "Andri Berger";
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel" # sudo
      "networkmanager"
    ];
    # openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAA..." ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-bak";
    extraSpecialArgs = { inherit inputs; };
    users.${username} = {
      imports = [
        ../modules/cli.nix
        ../modules/viewers.nix
        ../modules/yazi.nix
        ../modules/neovim.nix
      ];
      # Keep in sync with system.stateVersion when first installed; don't bump later.
      home.stateVersion = "26.11";
    };
  };
}
