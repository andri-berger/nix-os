-- Typst: cross-references between paragraphs that survive renumbering.
--
-- In the file, a paragraph gets a stable anchor and a reference points to it,
-- both as Typst block comments (invisible in the PDF):
--   anchor     /*#k7m2*/   at the start of the target paragraph
--   reference  /*@k7m2*/   anywhere in the text
-- In Neovim both are hidden; a reference is shown as an underlined "12" (the target's
-- current paragraph number), and the anchor as underlined "03 07" (the paragraphs that
-- point to it. Both update live when paragraphs move.
--
--   <leader>r   insert a reference: asks for the paragraph number
--   gd          on a reference: jump to its target (Ctrl-o jumps back)
--               on an anchor: jump back to the origin; with several,
--               2gd goes to the second one, plain gd lists them
--   <leader>b   list all references pointing to the current paragraph (backlinks)
local M = {}

local ns = vim.api.nvim_create_namespace("typst-verweise")
local nummern = require("typst-nummern")

local ANKER = "/%*#(%w+)%*/"
local VERWEIS = "/%*@(%w+)%*/"

-- All matches of a pattern: { { zeile (1-based), von (0-based col), bis, id } }
local function finden(buf, muster)
  local treffer = {}
  for i, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    local start = 1
    while true do
      local von, bis, id = l:find(muster, start)
      if not von then break end
      table.insert(treffer, { zeile = i, von = von - 1, bis = bis, id = id })
      start = bis + 1
    end
  end
  return treffer
end

-- Paragraph number for a line: the paragraph whose block contains it
local function absatz_von(absaetze, zeile)
  local n
  for i, z in ipairs(absaetze) do
    if z <= zeile then n = i else break end
  end
  return n
end

-- Line range of paragraph n: from its first line to the line before the next blank/heading
local function absatz_bereich(buf, absaetze, n)
  local von = absaetze[n]
  local zeilen = vim.api.nvim_buf_get_lines(buf, von - 1, -1, false)
  local bis = von
  for i = 2, #zeilen do
    if zeilen[i]:match("^%s*$") or zeilen[i]:match("^=+") then break end
    bis = von + i - 1
  end
  return von, bis
end

local function anker_tabelle(buf)
  local t = {}
  for _, a in ipairs(finden(buf, ANKER)) do t[a.id] = a end
  return t
end

function M.anzeigen(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local absaetze = nummern.zaehlen(buf)
  local anker = anker_tabelle(buf)
  local verweise = finden(buf, VERWEIS)
  local herkunft = {}   -- id -> list of source paragraph numbers
  for _, v in ipairs(verweise) do
    herkunft[v.id] = herkunft[v.id] or {}
    table.insert(herkunft[v.id], ("%02d"):format(absatz_von(absaetze, v.zeile) or 0))
  end
  for id, a in pairs(anker) do
    vim.api.nvim_buf_set_extmark(buf, ns, a.zeile - 1, a.von, { end_col = a.bis, conceal = "" })
    if herkunft[id] then
      vim.api.nvim_buf_set_extmark(buf, ns, a.zeile - 1, a.von, {
        virt_text = (function()
          local teile = {}
          for _, nr in ipairs(herkunft[id]) do
            table.insert(teile, { nr, "Underlined" })
            table.insert(teile, { " " })
          end
          return teile
        end)(),
        virt_text_pos = "inline",
      })
    end
  end
  for _, v in ipairs(verweise) do
    local ziel = anker[v.id]
    local n = ziel and absatz_von(absaetze, ziel.zeile)
    vim.api.nvim_buf_set_extmark(buf, ns, v.zeile - 1, v.von, { end_col = v.bis, conceal = "" })
    vim.api.nvim_buf_set_extmark(buf, ns, v.zeile - 1, v.von, {
      virt_text = { { n and ("%02d"):format(n) or "??", n and "Underlined" or "ErrorMsg" }, { " " } },
      virt_text_pos = "inline",
    })
  end
end

local function neue_id(anker)
  local zeichen = "abcdefghijkmnpqrstuvwxyz23456789"
  while true do
    local id = ""
    for _ = 1, 4 do
      local i = math.random(#zeichen)
      id = id .. zeichen:sub(i, i)
    end
    if not anker[id] then return id end
  end
end

-- Insert a reference to paragraph n after the cursor; create the anchor if needed
function M.einfuegen(n)
  local buf = vim.api.nvim_get_current_buf()
  local absaetze = nummern.zaehlen(buf)
  if not absaetze[n] then
    vim.notify(("Nur %d Absätze"):format(#absaetze))
    return
  end
  local anker = anker_tabelle(buf)
  local von, bis = absatz_bereich(buf, absaetze, n)
  local id
  for aid, a in pairs(anker) do
    if a.zeile >= von and a.zeile <= bis then id = aid; break end
  end
  local cur = vim.api.nvim_win_get_cursor(0)
  if not id then
    id = neue_id(anker)
    vim.api.nvim_buf_set_text(buf, von - 1, 0, von - 1, 0, { "/*#" .. id .. "*/" })
    if cur[1] == von then cur[2] = cur[2] + #id + 5 end
  end
  -- at the cursor, before the character under it (like `i`); never inside an anchor
  local col = cur[2]
  for _, a in pairs(anker_tabelle(buf)) do
    if a.zeile == cur[1] and col >= a.von and col < a.bis then col = a.bis end
  end
  local text = "/*@" .. id .. "*/"
  vim.api.nvim_buf_set_text(buf, cur[1] - 1, col, cur[1] - 1, col, { text })
  vim.api.nvim_win_set_cursor(0, { cur[1], col + #text - 1 })
  M.anzeigen(buf)
end

-- Jump to the target of the reference under / after / before the cursor on this line
function M.folgen()
  local buf = vim.api.nvim_get_current_buf()
  local cur = vim.api.nvim_win_get_cursor(0)
  local auf_zeile = {}
  for _, v in ipairs(finden(buf, VERWEIS)) do
    if v.zeile == cur[1] then table.insert(auf_zeile, v) end
  end
  if #auf_zeile == 0 then
    -- an anchor on this line: go back to where it is referenced from
    for id, a in pairs(anker_tabelle(buf)) do
      if a.zeile == cur[1] then
        local quellen = {}
        for _, v in ipairs(finden(buf, VERWEIS)) do
          if v.id == id then table.insert(quellen, v) end
        end
        if #quellen == 0 then vim.notify("Kein Verweis zeigt hierher"); return end
        local wahl = quellen[vim.v.count] or (#quellen == 1 and quellen[1])
        if not wahl then return M.rueckverweise() end
        vim.cmd("normal! m'")
        vim.api.nvim_win_set_cursor(0, { wahl.zeile, wahl.von })
        return
      end
    end
    return vim.lsp.buf.definition()   -- neither: normal "go to definition"
  end
  local wahl = auf_zeile[#auf_zeile]
  for _, v in ipairs(auf_zeile) do
    if v.bis > cur[2] then wahl = v; break end
  end
  local ziel = anker_tabelle(buf)[wahl.id]
  if not ziel then
    vim.notify("Verweisziel fehlt (Anker /*#" .. wahl.id .. "*/ gelöscht?)", vim.log.levels.WARN)
    return
  end
  vim.cmd("normal! m'")
  vim.api.nvim_win_set_cursor(0, { ziel.zeile, 0 })
end

-- Location list of all references pointing to the paragraph under the cursor
function M.rueckverweise()
  local buf = vim.api.nvim_get_current_buf()
  local absaetze = nummern.zaehlen(buf)
  local n = absatz_von(absaetze, vim.api.nvim_win_get_cursor(0)[1])
  if not n then return end
  local von, bis = absatz_bereich(buf, absaetze, n)
  local ids = {}
  for id, a in pairs(anker_tabelle(buf)) do
    if a.zeile >= von and a.zeile <= bis then ids[id] = true end
  end
  local liste = {}
  for _, v in ipairs(finden(buf, VERWEIS)) do
    if ids[v.id] then
      local quelle = absatz_von(absaetze, v.zeile)
      local text = vim.api.nvim_buf_get_lines(buf, v.zeile - 1, v.zeile, false)[1]
      table.insert(liste, {
        bufnr = buf, lnum = v.zeile, col = v.von + 1,
        text = ("Absatz %02d: %s"):format(quelle or 0, (text:gsub("/%*[#@]%w+%*/", ""))),
      })
    end
  end
  if #liste == 0 then
    vim.notify(("Keine Verweise auf Absatz %02d"):format(n))
    return
  end
  vim.fn.setloclist(0, {}, " ", { title = ("Verweise auf Absatz %02d"):format(n), items = liste })
  vim.cmd("lopen")
end

function M.einrichten(buf)
  if buf == 0 or buf == nil then buf = vim.api.nvim_get_current_buf() end
  local opts = { buffer = buf }
  vim.keymap.set("n", "<leader>r", function()
    vim.ui.input({ prompt = "Verweis auf Absatz Nr.: " }, function(eingabe)
      local n = tonumber(eingabe or "")
      if n then M.einfuegen(n) end
    end)
  end, vim.tbl_extend("force", opts, { desc = "Insert reference to paragraph" }))
  vim.keymap.set("n", "gd", M.folgen,
    vim.tbl_extend("force", opts, { desc = "Follow paragraph reference" }))
  vim.keymap.set("n", "<leader>b", M.rueckverweise,   -- b = backlinks
    vim.tbl_extend("force", opts, { desc = "References to this paragraph" }))
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufEnter" }, {
    buffer = buf,
    callback = function() M.anzeigen(buf) end,
  })
  -- The markers are hidden, so the cursor must never rest inside one: in insert
  -- mode typing would split it (/*@ab12*/ -> /*@abXYZ12*/), in normal mode `l`
  -- would walk through invisible characters and seem stuck. Step over them.
  local vorher = { 0, 0 }
  local function ueberspringen(einfuegen)
    local cur = vim.api.nvim_win_get_cursor(0)
    local line = vim.api.nvim_get_current_line()
    for _, muster in ipairs({ ANKER, VERWEIS }) do
      local start = 1
      while true do
        local von, bis = line:find(muster, start)
        if not von then break end
        -- marker occupies 0-based cols von-1 .. bis-1; in insert mode the cursor may
        -- sit right before it (col von-1), in normal mode it must not touch it at all
        local innen = einfuegen and (cur[2] > von - 1 and cur[2] < bis)
          or (not einfuegen and cur[2] >= von - 1 and cur[2] <= bis - 1)
        if innen then
          local links = vorher[1] == cur[1] and vorher[2] >= bis   -- came from the right?
          local ziel
          if einfuegen then
            ziel = links and von - 1 or bis
          elseif links then
            ziel = math.max(von - 2, 0)
          else
            ziel = bis < #line and bis or math.max(von - 2, 0)
          end
          vim.api.nvim_win_set_cursor(0, { cur[1], ziel })
          vorher = vim.api.nvim_win_get_cursor(0)
          -- a marker may directly follow another one: check again
          if ziel ~= cur[2] then return ueberspringen(einfuegen) end
          return
        end
        start = bis + 1
      end
    end
    vorher = cur
  end
  vim.api.nvim_create_autocmd("CursorMovedI", {
    buffer = buf,
    callback = function() ueberspringen(true) end,
  })
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function() ueberspringen(false) end,
  })
  M.anzeigen(buf)
end

return M
