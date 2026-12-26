# Viewers: terminal, video, PDF, images and wallpaper. Home Manager module,
# imported from hosts/user.nix.
{ pkgs, ... }:
{
  # Packages: swayimg (below) + ghostty, mpv, zathura, wpaperd (programs.* / services.*)
  home.packages = [ pkgs.swayimg ]; # image viewer (default config)

  # Terminal
  programs.ghostty = {
    enable = true;
    settings = {
      window-padding-x = 6;
      window-padding-y = 6;
      mouse-hide-while-typing = true;
      font-family = "Terminal";
      keybind = [
        "ctrl+shift+k=scroll_page_lines:-1"
        "ctrl+shift+j=scroll_page_lines:1"
      ];
    };
  };

  # Video player
  programs.mpv = {
    enable = true;
    config = {
      osc = "yes";
      osd-bar = "yes";
      osd-level = 1;
      osd-on-seek = "bar";
      osd-align-x = "left";
      osd-align-y = "top";
      osd-bar-w = 75;
      osd-bar-h = 3.125;
      osd-margin-x = 16;
      osd-margin-y = 16;
      osd-bar-align-x = 0;
      osd-bar-align-y = 0;
      osd-bar-outline-size = 0.5;
      osd-bar-marker-scale = 1.3;
      osd-bar-marker-min-size = 1.6;
      osd-playing-msg-duration = 1000;
      osd-bar-marker-style = "line";
      osd-playlist-entry = "title";
      osd-duration = 1000;
      force-window = "immediate";
    };
    # bindings = { };  # your old input.conf only had the default (commented) bindings
  };

  # PDF viewer with vim keys
  programs.zathura = {
    enable = true;
    options = {
      selection-clipboard = "clipboard";
      recolor = false;
      font = "monospace 12";
      scroll-step = 50;
      zoom-step = 10;
      window-title-basename = true;
      adjust-open = "best-fit";
    };
  };

  services.wpaperd = {
    enable = true;
    settings = {
      # Every monitor (none has its own section, so all use these)
      default = {
        path = "/home/andriberger-3/00 Asset/";
        group = 1; # monitors change wallpaper together
        mode = "center";
        duration = "60s";
        sorting = "random";
        transition-time = 200;
      };
    };
  };
}
