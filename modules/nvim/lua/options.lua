vim.o.relativenumber = false
vim.o.ruler = false
vim.o.showcmd = false
vim.o.showmode = false
vim.o.spell = false
vim.o.title = false

vim.o.autoindent = true
vim.o.autoread = true
vim.o.breakindent = true
vim.o.cursorline = true
vim.o.expandtab = true
vim.o.hlsearch = true
vim.o.ignorecase = true
vim.o.incsearch = true
vim.o.linebreak = true
vim.o.number = true
vim.o.smartcase = true
vim.o.smoothscroll = true
vim.o.termguicolors = true
vim.o.undofile = true
vim.o.wrap = true

vim.o.cmdheight = 0
vim.o.laststatus = 0
vim.o.numberwidth = 8
vim.o.scrolloff = 8
vim.o.shiftwidth = 2
vim.o.showtabline = 1
vim.o.softtabstop = 2
vim.o.tabstop = 2
vim.o.textwidth = 75
vim.o.timeoutlen = 1000
vim.o.undolevels = 10000
vim.o.undoreload = 100000
vim.o.updatetime = 250

vim.o.showbreak = ""
vim.o.colorcolumn = ""
vim.o.signcolumn = "no"
-- vim.o.background: set from Stylix's polarity in modules/neovim.nix
vim.o.inccommand = 'split'
vim.o.clipboard = "unnamedplus"
-- vim.cmd.colorscheme("default")   -- colours come from Stylix (modules/theme.nix)
-- vim.opt.formatoptions:append("a")
vim.opt.whichwrap:append("<,>,[,]")
vim.opt.fillchars:append({
	stl = " ", stlnc = " ", eob = " " })

vim.api.nvim_create_autocmd("BufReadPost", {
  callback = function(ev)
    if vim.bo[ev.buf].buftype == "" then
      vim.bo[ev.buf].bufhidden = "wipe"
    end
  end,
})

-- Scroll the Typst preview to the cursor. Unlike :TypstPreviewSyncCursor it never
-- sends a position the preview can't resolve: blank lines use the next text line,
-- and the column is moved into the middle of the line (line starts often fail).
function _G.typst_preview_sync()
  local ok, servers = pcall(require, "typst-preview.servers")
  if not ok then return end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local last = vim.api.nvim_buf_line_count(0)
  while row < last and vim.fn.getline(row):match("^%s*$") do row = row + 1 end
  local line = vim.fn.getline(row)
  local mitte = vim.fn.byteidx(line, math.floor(vim.fn.strchars(line) / 2))  -- middle, on a char boundary
  for _, ser in pairs(servers.get_all()) do
    -- skip while the preview itself is moving the cursor (click in the preview)
    if not ser.suppress then ser.write(vim.json.encode({
      event = "panelScrollTo",
      filepath = vim.api.nvim_buf_get_name(0),
      line = row - 1,
      character = mitte,
    }) .. "\n") end
  end
end

-- Typst: start the preview automatically when a .typ file is opened
-- (only with a real UI, not twice for the same file, and only in ONE Neovim at a
-- time: a lock file records which Neovim owns the preview; any other Neovim,
-- whatever file it opens, doesn't start one)
local function preview_sperre()
  local dir = (vim.env.XDG_RUNTIME_DIR or "/tmp") .. "/typst-preview-nvim"
  vim.fn.mkdir(dir, "p")
  return dir .. "/besitzer"
end

local function sperre_frei(datei)
  local f = io.open(datei, "r")
  if not f then return true end
  local pid = tonumber(f:read("*l") or "")
  f:close()
  if not pid or pid == vim.fn.getpid() then return true end
  -- owner still alive and still a Neovim?
  local cmd = io.open("/proc/" .. pid .. "/comm", "r")
  if not cmd then return true end
  local name = cmd:read("*l") or ""
  cmd:close()
  return not name:match("nvim")
end

-- Is a preview server (tinymist preview) already running for another Neovim?
-- Independent of the lock file, so it also catches Neovims with an older config.
local function fremde_vorschau()
  local ich = vim.fn.getpid()
  for _, pid in ipairs(vim.fn.split(vim.fn.system({ "pgrep", "-x", "tinymist" }), "\n")) do
    local f = io.open("/proc/" .. pid .. "/cmdline", "r")
    local cmd = f and f:read("*a") or ""
    if f then f:close() end
    if cmd:find("preview", 1, true) then
      local st = io.open("/proc/" .. pid .. "/stat", "r")
      local stat = st and st:read("*l") or ""
      if st then st:close() end
      local ppid = tonumber(stat:match("^%d+ %b() %a (%d+)"))
      if ppid and ppid ~= ich then return true end
    end
  end
  return false
end

vim.api.nvim_create_autocmd("BufReadPost", {
  pattern = "*.typ",
  callback = function(ev)
    if #vim.api.nvim_list_uis() == 0 then return end
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(ev.buf) or vim.api.nvim_get_current_buf() ~= ev.buf then return end
      local ok, servers = pcall(require, "typst-preview.servers")
      local config = require("typst-preview.config")
      local pfad = config.opts.get_main_file(vim.api.nvim_buf_get_name(ev.buf))
      if not ok or servers.get(pfad) ~= nil then return end
      local sperre = preview_sperre()
      if not sperre_frei(sperre) or fremde_vorschau() then return end   -- another Neovim has the preview
      local f = io.open(sperre, "w")
      if f then f:write(vim.fn.getpid()); f:close() end
      vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() os.remove(sperre) end })
      vim.cmd("TypstPreview")
    end)
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "typst",
  callback = function()
    -- vim.opt_local.formatoptions:append("a")
    -- ]] / [[ : next / previous heading; <leader>h : searchable heading list
    local heading = [[^=\+\s\+\S]]
    local opts = { buffer = true }
    vim.keymap.set({ "n", "x", "o" }, "]]", function() vim.fn.search(heading, "W") end,
      vim.tbl_extend("force", opts, { desc = "Next heading" }))
    vim.keymap.set({ "n", "x", "o" }, "[[", function() vim.fn.search(heading, "bW") end,
      vim.tbl_extend("force", opts, { desc = "Previous heading" }))
    vim.keymap.set("n", "<leader>h", "<cmd>FzfLua lsp_document_symbols<cr>",
      vim.tbl_extend("force", opts, { desc = "Headings (search)" }))
    vim.keymap.set("n", "<leader>p", typst_preview_sync,
      vim.tbl_extend("force", opts, { desc = "Preview: scroll to cursor" }))
    -- v = view: toggle the preview – open it, or stop it AND close its Firefox window
    -- (the plugin only stops the server and leaves the window standing)
    vim.keymap.set("n", "<leader>v", function()
      local servers = require("typst-preview.servers")
      local pfad = require("typst-preview.config").opts.get_main_file(vim.api.nvim_buf_get_name(0))
      if servers.get(pfad) ~= nil then
        vim.cmd("TypstPreviewStop")
        -- Mango: close every window whose app id is typst-preview
        vim.fn.jobstart({ "sh", "-c", [[mmsg get all-clients | jq -r '.. | objects | select(.appid? == "typst-preview") | .id' | while read -r id; do mmsg dispatch killclient "client,$id"; done]] })
      else
        vim.cmd("TypstPreview")
      end
    end, vim.tbl_extend("force", opts, { desc = "Preview: open / close" }))
    require("typst-nummern").einrichten(0)
    require("typst-verweise").einrichten(0)
    -- hide anchors/references (/*#id*/, /*@id*/) in every mode, also on the cursor line
    vim.opt_local.conceallevel = 2
    vim.opt_local.concealcursor = "nvic"
    -- Safety net: stray terminal key codes like "K<t_\x0f1>gk" sometimes end up in
    -- the text and break compilation; remove them on every save (auto-save included)
    vim.api.nvim_create_autocmd("BufWritePre", {
      buffer = 0,
      callback = function()
        local pos = vim.api.nvim_win_get_cursor(0)
        local ok = pcall(vim.cmd, [[silent keeppatterns %s/K<t_[^>]\{,4}>gk//ge]])
        if ok then pcall(vim.api.nvim_win_set_cursor, 0, pos) end
      end,
    })
    -- Follow the cursor: on every line change sync the preview with our robust
    -- function (the plugin's own follow_cursor sends the exact column, which the
    -- preview can't resolve at the start of a line, so it is switched off)
    local letzte_zeile = vim.api.nvim_win_get_cursor(0)[1]
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      buffer = 0,
      callback = function()
        local zeile = vim.api.nvim_win_get_cursor(0)[1]
        if zeile ~= letzte_zeile then vim.schedule(typst_preview_sync) end
        letzte_zeile = zeile
      end,
    })
  end,
})

vim.filetype.add({
  pattern = {
    ['.*/ghostty/config'] = 'confini',           -- Ghostty specifically
    ['.*/%.config/.*/config'] = 'confini',        -- any extensionless ~/.config/*/config
  },
})

-- Fewer messages on opening files (no file info, no "written" etc.), so no "Press ENTER"
vim.opt.shortmess:append("aoOstTWIcCF")
