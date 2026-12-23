# Theme + fonts for everything. Colours and default fonts via Stylix (Tokyo Night),
# plus extra fonts and the "Terminal" font alias.
# Stylix themes Ghostty, bat, fzf, zathura, mpv, GTK, ... automatically.
# Change the look here; don't set colours in the individual programs.
{ inputs, pkgs, ... }:
let
  # URW base35 fonts (Nimbus Mono PS / Sans / Roman), not packaged in nixpkgs.
  urw-base35-fonts = pkgs.runCommand "urw-base35-fonts" { } ''
    mkdir -p $out/share/fonts/opentype
    cp ${
      pkgs.fetchFromGitHub {
        owner = "ArtifexSoftware";
        repo = "urw-base35-fonts";
        tag = "20200910";
        hash = "sha256-YQl5IDtodcbTV3D6vtJi7CwxVtHHl58fG6qCAoSaP4U=";
      }
    }/fonts/*.otf $out/share/fonts/opentype/
  '';

  # Light or dark: switch only this. It picks the matching scheme (all colours,
  # incl. Ghostty, yazi, bat, fzf, Neovim) and tells GTK/Qt apps which to prefer.
  # Other schemes: ls $(nix build --print-out-paths nixpkgs#base16-schemes)/share/themes
  polarity = "light";
  scheme = {
    dark = "tokyo-night-dark";
    light = "tokyo-night-light";
  };
in
{
  imports = [ inputs.stylix.nixosModules.stylix ];

  # Packages: these extra fonts (system-wide) + via Stylix: urw-base35-fonts
  # (above), bibata-cursors, base16-schemes
  fonts.packages = with pkgs; [
    jetbrains-mono
    fira-code
    fira-mono
    roboto-mono
    geist-font # Geist + Geist Mono
    montserrat
    eb-garamond
    crimson
    cormorant
    spectral
    libre-baskerville
  ];

  stylix = {
    enable = true;
<<<<<<< Updated upstream
    inherit polarity; # set at the top of this file
    base16Scheme = "${pkgs.base16-schemes}/share/themes/${scheme.${polarity}}.yaml";
=======
    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/terracotta.yaml";
>>>>>>> Stashed changes
    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };
    fonts = {
      monospace = {
        package = urw-base35-fonts;
        name = "Nimbus Mono PS";
      };
      sansSerif = {
        package = urw-base35-fonts;
        name = "Nimbus Sans";
      };
      serif = {
        package = urw-base35-fonts;
        name = "Nimbus Roman";
      };
    };
  };

  # Ghostty keeps your own "Terminal" font (see below);
  # it still gets the Stylix colours.
  home-manager.sharedModules = [ { stylix.targets.ghostty.fonts.enable = false; } ];

  # "Terminal": your own font family name for the terminal (Ghostty, and so
  # Neovim, yazi). Change the font here, then restart the program.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <alias binding="strong">
        <family>Terminal</family>
        <prefer><family>JetBrains Mono</family></prefer>
      </alias>
    </fontconfig>
  '';
}
