# Theme + fonts for everything. Colours and default fonts via Stylix (Tokyo Night),
# plus extra fonts and the "Terminal" font alias.
# Stylix themes Ghostty, bat, fzf, zathura, mpv, GTK, ... automatically.
# Change the look here; don't set colours in the individual programs.
{ inputs, pkgs, ... }:
let
  # Light or dark: switch only this. It picks the matching scheme (all colours,
  # incl. Ghostty, yazi, bat, fzf, Neovim) and tells GTK/Qt apps which to prefer.
  # Other schemes: ls $(nix build --print-out-paths nixpkgs#base16-schemes)/share/themes
  polarity = "dark";
  scheme = {
    dark = "tokyo-night-dark";
    light = "tokyo-night-light";
  };
in
{
  imports = [ inputs.stylix.nixosModules.stylix ];

  # Packages: these extra fonts (system-wide) + via Stylix: gyre-fonts,
  # bibata-cursors, base16-schemes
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
    inherit polarity; # set at the top of this file
    base16Scheme = "${pkgs.base16-schemes}/share/themes/${scheme.${polarity}}.yaml";
    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };
    # TeX Gyre: the URW designs (Courier, Helvetica, Times clones), extended
    # with more characters and better kerning.
    fonts = {
      monospace = {
        package = pkgs.gyre-fonts;
        name = "TeX Gyre Cursor";
      };
      sansSerif = {
        package = pkgs.gyre-fonts;
        name = "TeX Gyre Heros";
      };
      serif = {
        package = pkgs.gyre-fonts;
        name = "TeX Gyre Termes";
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
