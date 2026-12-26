# Viewers: terminal, video, PDF, images and wallpaper. Home Manager module,
# imported from hosts/user.nix.
{ pkgs, ... }:
{
  # Packages: swayimg (below) + ghostty, mpv, zathura, wpaperd (programs.* / services.*)
  home.packages = [ pkgs.swayimg ]; # image viewer (default config)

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

  programs.mpv = {
    enable = true;
    config = {
      osc = "no";
      osd-bar = "no";
      osd-level = 0;
      force-window = "immediate";
    };
  };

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
      default = {
        path = "/home/andriberger-3/00 Asset/";
        group = 1;
        mode = "center";
        duration = "60s";
        sorting = "random";
        transition-time = 200;
      };
    };
  };
}
