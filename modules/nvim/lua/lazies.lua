-- lazy.nvim, with all plugins provided by Nix (modules/neovim.nix):
-- lazy only loads them (keys, events, opts as before), it never downloads or
-- updates anything. Versions come from the flake; update with `nix flake update`.
vim.opt.rtp:prepend(vim.g.nix_lazy_nvim)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)

-- Setup lazy.nvim
require("lazy").setup({
  spec = {
    -- import your plugins
    { import = "plugins" },
  },
  -- every plugin comes from the Nix-built folder, matched by its repo name
  dev = { path = vim.g.nix_lazy_plugins, patterns = { "" }, fallback = false },
  install = { missing = false },
  checker = { enabled = false },
  change_detection = { enabled = false },
  lockfile = vim.fn.stdpath("state") .. "/lazy-lock.json", -- unused, keeps ~/.config clean
  -- keep what Nix puts on the runtimepath (Stylix colours, treesitter parser)
  performance = { reset_packpath = false, rtp = { reset = false } },
  rocks = { enabled = false },
})
