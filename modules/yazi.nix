# yazi: terminal file manager, converted from your old ~/.config/yazi.
# Home Manager module, imported from hosts/user.nix. Colours come from Stylix.
# Start it with `y`: when you quit, the shell stays in the folder you were in.
{ pkgs, ... }:
let
  # duckdb previews for table-like files
  duckdbFiles = [ "*.csv" "*.tsv" "*.parquet" "*.xlsx" "*.db" "*.duckdb" ];
in
{
  # Packages: yazi (programs.yazi) + only for yazi: duckdb and preview helpers
  programs.yazi = {
    enable = true;
    extraPackages = with pkgs; [
      duckdb # duckdb plugin
      ffmpegthumbnailer # video thumbnails
      poppler-utils # PDF previews
      _7zz # archive previews
      jq # JSON previews
      file # file type detection
      imagemagick # more image formats (HEIC, ...)
      resvg # SVG previews
    ];

    plugins = {
      no-status = pkgs.yaziPlugins.no-status; # hides the status bar (set up below)
      duckdb = {
        package = pkgs.yaziPlugins.duckdb; # previews CSV, Parquet, Excel, databases
        setup = true;
      };
    };

    initLua = ''
      require("zoxide"):setup { update_db = true }

      -- auto-layout (from josephschmitt/auto-layout.yazi, ported to yazi 26):
      -- 3 columns when wide, 2 when medium, 1 when narrow.
      local breakpoint_large, breakpoint_medium = 100, 50
      function Tab:layout()
        local r = rt.mgr.ratio
        local all = r[1] + r[2] + r[3]
        local w = self._area.w
        local c
        if w > breakpoint_large then
          c = { r[1], r[2], r[3] }
        elseif w > breakpoint_medium then
          c = { 0, r[2] + r[1], r[3] + r[1] }
        else
          c = { 0, all, 0 }
        end
        self._chunks = ui.Layout()
          :direction(ui.Layout.HORIZONTAL)
          :constraints({
            ui.Constraint.Ratio(c[1], all),
            ui.Constraint.Ratio(c[2], all),
            ui.Constraint.Ratio(c[3], all),
          })
          :split(self._area)
      end

      -- after auto-layout, since it wraps Tab:layout
      require("no-status"):setup()
    '';

    settings = {
      preview.wrap = "yes";
      mgr = {
        show_hidden = true;
        ratio = [ 4 4 4 ];
      };

      opener = {
        pdf = [ { run = "zathura %s"; desc = "zathura"; orphan = true; } ];
        text = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        edit = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        bulk-rename = [ { run = "nvim %s"; desc = "neovim"; block = true; } ];
        video = [ { run = "mpv %s"; desc = "mpv"; orphan = true; } ];
        audio = [ { run = "mpv %s"; desc = "mpv"; orphan = true; } ];
        image = [ { run = "swayimg %s"; desc = "swayimg"; orphan = true; } ];
        open = [ { run = "xdg-open %s"; desc = "Open"; } ];
        # code = [ { run = "idea %s"; desc = "intellij"; orphan = true; } ]; # IntelliJ isn't installed
      };

      open = {
        prepend_rules = [ { url = "bulk-rename.txt"; use = "bulk-rename"; } ];
        rules = [
          { mime = "application/pdf"; use = "pdf"; }
          { mime = "application/json"; use = "text"; }
          { mime = "video/*"; use = "video"; }
          { mime = "audio/*"; use = "audio"; }
          { mime = "image/*"; use = "image"; }
          { mime = "text/*"; use = "text"; }
          { url = "*.md"; use = "text"; }
          { url = "*"; use = "text"; }
        ];
      };

      plugin = {
        prepend_previewers = map (url: { inherit url; run = "duckdb"; }) duckdbFiles;
        prepend_preloaders = map (url: {
          inherit url;
          run = "duckdb";
          multi = false;
        }) (pkgs.lib.remove "*.db" (pkgs.lib.remove "*.duckdb" duckdbFiles));
      };
    };

    keymap.mgr.prepend_keymap = [
      { on = [ "g" "o" ]; run = "plugin duckdb -open"; desc = "Open with duckdb"; }
      { on = [ "g" "u" ]; run = "plugin duckdb -ui"; desc = "Open with duckdb UI"; }
      # Scroll duckdb previews sideways (replaces back/forward on H/L):
      # { on = "H"; run = "plugin duckdb -1"; desc = "duckdb: scroll left"; }
      # { on = "L"; run = "plugin duckdb +1"; desc = "duckdb: scroll right"; }
      # { on = [ "g" "f" ]; run = ''search_do --via=fd --args="-tf -d3"''; }
    ];
  };
}
