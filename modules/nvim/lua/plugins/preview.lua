return {
  'chomosuke/typst-preview.nvim',
  version = '1.*',
  enabled = true,
  lazy = false,
  opts = {
    debug = false,
    follow_cursor = false,   -- handled in options.lua (robust at line start)
    partial_rendering = true,
    invert_colors = 'always',
    open_cmd = vim.fn.expand('~/.config/preview/open') .. ' %s',
    -- open_cmd = 'google-chrome-stable --new-window --app=%s',
    dependencies_bin = {
      tinymist = 'tinymist',
    },
    -- project root = folder that contains "50 Marcel-Proust" (works without TYPST_ROOT,
    -- e.g. when Neovim is started from yazi); otherwise TYPST_ROOT, else the file's folder
    get_root = function(path_of_main_file)
      return vim.fs.root(path_of_main_file, { "50 Marcel-Proust" })
        or os.getenv("TYPST_ROOT")
        or vim.fs.dirname(vim.fn.fnamemodify(path_of_main_file, ":p"))
    end,
  },
}
