# Viewers: terminal, video, PDF, images and wallpaper. Home Manager module,
# imported from hosts/user.nix.
{ pkgs, ... }:
{

  programs.ghostty = {
    enable = true;
    settings = {
      window-padding-x = 6;
      window-padding-y = 6;
      mouse-hide-while-typing = true;
      font-family = "Terminal";
      keybind = [
        "super+t=scroll_page_lines:-1"
        "super+g=scroll_page_lines:1"
      ];
    };
  };

  programs.mpv = {
    enable = true;
    config = {
      osc = "no";
      osd-bar = "no";
      force-window = "immediate";
      osd-level = 0;
    };
  };

  programs.zathura = {
    enable = true;
    options = {
      selection-clipboard = "clipboard";
      adjust-open = "best-fit";
      font = "monospace 12";
      recolor = false;
      scroll-step = 50;
      zoom-step = 10;
      window-title-basename = true;
    };
  };

  programs.swayimg = {
    enable = true;
    initLua = ''
      swayimg.decoration = false
      swayimg.text.visible = false
      swayimg.viewer.on_key("q", function() swayimg.exit() end)
      swayimg.gallery.on_key("q", function() swayimg.exit() end)
    '';
  };

  services.wpaperd = {
    enable = true;
    settings = {
      default = {
        path = "/home/andriberger-3/00 Asset/";
        mode = "center";
        duration = "60s";
        sorting = "random";
        transition-time = 200;
        group = 1;
      };
    };
  };
}
