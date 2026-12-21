-- Typst: number paragraphs (shown as dimmed prefixes, not written into the file)
-- and jump to them by number.
--   12<Enter>  jump to paragraph 12 (without a count Enter works as usual)
--   12gh       the same
--   } / {      next / previous paragraph, landing on its first line (also 3})
--              operators keep Vim's meaning: d}, y{, c} … work as usual
--   Ctrl-ä / Ctrl-ö   the same as } / { without AltGr (also d Ctrl-ä …)
--   Alt-ä / Alt-ö     move the whole paragraph down / up (3 Alt-ä: three places)
--   <leader>n  numbers on/off
-- A paragraph is a block of text lines separated by blank lines. Headings
-- (= / == / …) are counted separately. Code lines (#…, //…) and "====" gap
-- markers are not counted.
local M = {}

local ns = vim.api.nvim_create_namespace("typst-nummern")
local an = true

local function ist_ueberschrift(l) return l:match("^=+%s+%S") ~= nil end
local function ist_trenner(l) return l:match("^%s*$") or l:match("^=+%s*$") end
local function ist_code(l) return l:match("^%s*#") or l:match("^%s*//") end

-- Start lines (1-based) of all paragraphs and headings
function M.zaehlen(buf)
  local zeilen = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local absaetze, ueberschriften = {}, {}
  local im_absatz = false
  for i, l in ipairs(zeilen) do
    if ist_ueberschrift(l) then
      table.insert(ueberschriften, i)
      im_absatz = false
    elseif ist_trenner(l) then
      im_absatz = false
    elseif not im_absatz then
      if not ist_code(l) then table.insert(absaetze, i) end
      im_absatz = true
    end
  end
  return absaetze, ueberschriften
end

-- Index of the paragraph whose numbered (first) line the cursor is on, else nil
local function aktiver(buf, absaetze)
  if vim.api.nvim_get_current_buf() ~= buf then return nil end
  local zeile = vim.api.nvim_win_get_cursor(0)[1]
  for n, z in ipairs(absaetze) do
    if z == zeile then return n end
    if z > zeile then break end
  end
  return nil
end

local zuletzt = {}   -- per buffer: active paragraph at the last redraw

function M.anzeigen(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if not an then return end
  local absaetze = M.zaehlen(buf)
  local aktiv = aktiver(buf, absaetze)
  zuletzt[buf] = aktiv
  for n, z in ipairs(absaetze) do
    vim.api.nvim_buf_set_extmark(buf, ns, z - 1, 0, {
      -- colored like the line numbers; on the cursor line like the current line number
      virt_text = { { ("%02d "):format(n), n == aktiv and "CursorLineNr" or "LineNr" } },
      virt_text_pos = "inline",
      right_gravity = false,   -- cursor/insert at line start lands after the number
    })
  end
end

local function springen(n)
  local absaetze = M.zaehlen(0)
  local z = absaetze[n or vim.v.count1]
  if not z then
    vim.notify(("Nur %d Absätze"):format(#absaetze))
    return
  end
  vim.cmd("normal! m'")   -- so Ctrl-o jumps back
  vim.api.nvim_win_set_cursor(0, { z, 0 })
end

-- n-th next (richtung 1) or previous (-1) numbered paragraph start
local function blaettern(richtung)
  local absaetze = M.zaehlen(0)
  local zeile = vim.api.nvim_win_get_cursor(0)[1]
  local ziel
  for _ = 1, vim.v.count1 do
    ziel = nil
    if richtung > 0 then
      for _, z in ipairs(absaetze) do if z > zeile then ziel = z; break end end
    else
      for i = #absaetze, 1, -1 do if absaetze[i] < zeile then ziel = absaetze[i]; break end end
    end
    if not ziel then break end
    zeile = ziel
  end
  if zeile ~= vim.api.nvim_win_get_cursor(0)[1] then
    vim.cmd("normal! m'")
    vim.api.nvim_win_set_cursor(0, { zeile, 0 })
  end
end

-- Last line of the paragraph starting at line `von` (before the next blank line or heading)
local function absatz_ende(zeilen, von)
  local bis = von
  while zeilen[bis + 1] and not ist_trenner(zeilen[bis + 1]) and not ist_ueberschrift(zeilen[bis + 1]) do
    bis = bis + 1
  end
  return bis
end

-- Swap the paragraph under the cursor with the previous (-1) or next (1) numbered
-- paragraph. Only the two text blocks change places; blank lines and headings in
-- between stay where they are. Anchors/references inside move with their text, and
-- the numbers are recomputed as usual. One undo step per move.
local function verschieben(richtung)
  local absaetze = M.zaehlen(0)
  local zeilen = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local cur = vim.api.nvim_win_get_cursor(0)
  local i
  for n, z in ipairs(absaetze) do
    if z <= cur[1] and cur[1] <= absatz_ende(zeilen, z) then i = n end
  end
  if not i then return vim.notify("Cursor steht in keinem Absatz") end
  for _ = 1, vim.v.count1 do
    local j = i + richtung
    if not absaetze[j] then break end
    local oben, unten = math.min(i, j), math.max(i, j)
    local a1, a2 = absaetze[oben], absatz_ende(zeilen, absaetze[oben])
    local b1, b2 = absaetze[unten], absatz_ende(zeilen, absaetze[unten])
    local neu = {}
    for k = b1, b2 do table.insert(neu, zeilen[k]) end
    for k = a2 + 1, b1 - 1 do table.insert(neu, zeilen[k]) end
    for k = a1, a2 do table.insert(neu, zeilen[k]) end
    vim.api.nvim_buf_set_lines(0, a1 - 1, b2, false, neu)
    -- cursor stays on the same line of the moved paragraph
    local versatz = cur[1] - absaetze[i]
    zeilen = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    absaetze = M.zaehlen(0)
    cur[1] = absaetze[j] + versatz
    i = j
  end
  vim.api.nvim_win_set_cursor(0, { cur[1], cur[2] })
end

function M.einrichten(buf)
  if buf == 0 or buf == nil then buf = vim.api.nvim_get_current_buf() end
  local opts = { buffer = buf }
  vim.keymap.set("n", "<CR>", function()
    local n = vim.v.count
    if n == 0 then return "<CR>" end
    vim.schedule(function() springen(n) end)
    return "<Esc>"   -- drop the count, the jump happens in springen()
  end, vim.tbl_extend("force", opts, { expr = true, desc = "Jump to paragraph [count]" }))
  vim.keymap.set("n", "gh", function() springen() end,
    vim.tbl_extend("force", opts, { desc = "Jump to paragraph [count]" }))
  vim.keymap.set({ "n", "x" }, "}", function() blaettern(1) end,
    vim.tbl_extend("force", opts, { desc = "Next paragraph (first line)" }))
  vim.keymap.set({ "n", "x" }, "{", function() blaettern(-1) end,
    vim.tbl_extend("force", opts, { desc = "Previous paragraph (first line)" }))
  -- Same without AltGr (Ctrl-ö = {, Ctrl-ä = }); in operators like d}/y{
  vim.keymap.set({ "n", "x" }, "<C-ä>", function() blaettern(1) end,
    vim.tbl_extend("force", opts, { desc = "Next paragraph (first line)" }))
  vim.keymap.set({ "n", "x" }, "<C-ö>", function() blaettern(-1) end,
    vim.tbl_extend("force", opts, { desc = "Previous paragraph (first line)" }))
  vim.keymap.set("o", "<C-ä>", "}", opts)
  vim.keymap.set("o", "<C-ö>", "{", opts)
  -- Move the whole paragraph down / up (like Alt-j / Alt-k for lines)
  vim.keymap.set("n", "<M-ä>", function() verschieben(1) end,
    vim.tbl_extend("force", opts, { desc = "Move paragraph down" }))
  vim.keymap.set("n", "<M-ö>", function() verschieben(-1) end,
    vim.tbl_extend("force", opts, { desc = "Move paragraph up" }))
  vim.keymap.set("n", "<leader>n", function()
    an = not an
    M.anzeigen(buf)
  end, vim.tbl_extend("force", opts, { desc = "Paragraph numbers on/off" }))
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufEnter" }, {
    buffer = buf,
    callback = function() M.anzeigen(buf) end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    buffer = buf,
    callback = function()
      if an and aktiver(buf, M.zaehlen(buf)) ~= zuletzt[buf] then M.anzeigen(buf) end
    end,
  })
  M.anzeigen(buf)
end

return M
