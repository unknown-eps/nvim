-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

if vim.g.vscode then
  local vscode = require("vscode")
  local function action(mode, lhs, command, desc)
    vim.keymap.set(mode, lhs, function()
      vscode.action(command)
    end, { desc = desc })
  end

  -- Let VS Code skip folded lines instead of revealing Neovim's hidden cursor.
  -- Like LazyVim: visible rows without a count, real lines with a count.
  for key, direction in pairs({ j = "down", k = "up" }) do
    vim.keymap.set("n", key, function()
      vscode.action("cursorMove", {
        args = { to = direction, by = vim.v.count == 0 and "wrappedLine" or "foldedLine", value = vim.v.count1 },
      })
    end, { desc = "Move " .. direction .. " by visible rows" })
  end

  -- Neovim owns Ctrl+W (vscode-neovim maps <C-w>h/j/k/l/s/v/q/o/=/...).
  vim.keymap.set("n", "<C-w>gd", function()
    require("config.vscode_definition").open()
  end, { desc = "Definition in vertical split" })
  vim.keymap.set("n", "<C-w><C-q>", "<Nop>", { desc = "Prevent accidental Ctrl-held quit" })

  -- Normal-mode Ctrl+Space (sent here by keybindings.json): append after the cursor and
  -- open VS Code's suggestions, like terminal Neovim. with_insert runs the action once VS
  -- Code is in Insert mode; it enters before the cursor, so step right unless the line is
  -- empty (Normal mode can't sit past the last character).
  vim.keymap.set("n", "<C-Space>", function()
    local empty = vim.fn.col("$") == 1
    vscode.with_insert(function()
      local commands = empty and {} or { "cursorRight" }
      commands[#commands + 1] = "editor.action.triggerSuggest"
      vscode.action("runCommands", { args = { commands = commands } })
    end)
  end, { desc = "Append and show completions" })

  -- VS Code sends Normal-mode Space as <F35> (keybindings.json), so it also completes a
  -- pending <C-w>. <C-w><Space> opens the Window menu, like LazyVim's window hydra.
  vim.keymap.set("n", "<F35>", function()
    vscode.action("whichkey.show")
  end, { desc = "Which-key menu" })
  vim.keymap.set("n", "<C-w><F35>", function()
    vscode.action("runCommands", {
      args = { commands = { "whichkey.show", { command = "whichkey.triggerKey", args = "w" } } },
    })
  end, { desc = "Window menu" })
  -- vscode-neovim reports operator-pending as Normal, so Space arrives as <F35> there too.
  vim.keymap.set("o", "<F35>", "<Space>", { desc = "Space motion (e.g. d<Space>)" })

  -- gc/gcc: Neovim's own comment operator (as in terminal Neovim, with ts-comments for the
  -- commentstring). It edits Neovim's buffer synchronously and vscode-neovim syncs the edit
  -- to VS Code, so counts, dot-repeat, the cursor, blank lines and keys typed right after
  -- gc behave exactly as in terminal Neovim. vscode-neovim's own gc runs VS Code's comment
  -- commands asynchronously (block comments for characterwise motions, and keys queued
  -- after it can land first). If Neovim has no commentstring for this language, fall back
  -- to VS Code's commentLine.
  local function comment()
    if vim.bo.commentstring == "" then
      vim.go.operatorfunc = "v:lua.require'config.vscode_parity'.comment_lines"
      return "g@"
    end
    return require("vim._comment").operator()
  end
  vim.keymap.set({ "n", "x" }, "gc", comment, { expr = true, desc = "Toggle comment" })
  vim.keymap.set("n", "gcc", function()
    return comment() .. "_"
  end, { expr = true, desc = "Toggle comment line" })

  -- Arrows are disabled in Normal mode; multicursor.nvim's layer still maps Left/Right.
  for _, key in ipairs({ "<Up>", "<Down>", "<Left>", "<Right>" }) do
    vim.keymap.set("n", key, "<Nop>", { desc = "Arrow movement disabled in Normal mode" })
  end

  -- LazyVim's LSP keys. Drop Neovim's default gr* LSP maps (no LSP client here) so gr fires at once.
  for _, lhs in ipairs({ "grr", "gra", "grn", "gri", "grt", "grx" }) do
    for _, mode in ipairs({ "n", "x" }) do
      pcall(vim.keymap.del, mode, lhs)
    end
  end
  action("n", "gr", "editor.action.goToReferences", "References")
  action("n", "gI", "editor.action.goToImplementation", "Goto Implementation")
  action("n", "gy", "editor.action.goToTypeDefinition", "Goto T[y]pe Definition")
  action("n", "gD", "editor.action.revealDeclaration", "Goto Declaration")
  action("n", "gK", "editor.action.triggerParameterHints", "Signature Help")

  -- These take a count in LazyVim (2]d jumps two diagnostics): run the VS Code jump that
  -- many times, in order.
  local function action_count(lhs, command, desc)
    vim.keymap.set("n", lhs, function()
      local commands = {}
      for i = 1, vim.v.count1 do
        commands[i] = command
      end
      vscode.action("runCommands", { args = { commands = commands } })
    end, { desc = desc })
  end
  action_count("]d", "editor.action.marker.next", "Next Diagnostic")
  action_count("[d", "editor.action.marker.prev", "Prev Diagnostic")
  action_count("]h", "workbench.action.editor.nextChange", "Next Hunk")
  action_count("[h", "workbench.action.editor.previousChange", "Prev Hunk")
  action_count("]]", "editor.action.wordHighlight.next", "Next Reference")
  action_count("[[", "editor.action.wordHighlight.prev", "Prev Reference")
  -- keybindings.json sends Alt+N/Alt+P here so the count reaches Neovim.
  action_count("<A-n>", "editor.action.wordHighlight.next", "Next Reference")
  action_count("<A-p>", "editor.action.wordHighlight.prev", "Prev Reference")
  action("n", "]b", "workbench.action.nextEditor", "Next Buffer")
  action("n", "[b", "workbench.action.previousEditor", "Prev Buffer")
  action("n", "]B", "workbench.action.moveEditorRightInGroup", "Move buffer next")
  action("n", "[B", "workbench.action.moveEditorLeftInGroup", "Move buffer prev")

  -- Visual-mode Space reaches Neovim (which-key only handles Normal mode). Replace LazyVim's
  -- Snacks picker / formatter maps, which don't work inside VS Code.
  local parity = require("config.vscode_parity")
  -- Expr maps: read the selection, start the search, then return <Esc> so Visual mode
  -- ends before any keys typed after the mapping run.
  local function visual_grep(lhs, kind, desc)
    vim.keymap.set("x", lhs, function()
      parity.grep(kind)
      return "<Esc>"
    end, { expr = true, desc = desc })
  end
  visual_grep("<leader>sw", "word", "Search selection (whole word)")
  visual_grep("<leader>sW", "word", "Search selection (whole word)")
  visual_grep("<leader>sr", "replace", "Search and replace selection")
  action("x", "<leader>cf", "editor.action.formatSelection", "Format selection")
  -- LazyVim's Visual <leader>ghs stages just the selected lines (gitsigns with a range).
  -- Pass the lines explicitly and leave Visual mode, like gitsigns' ":" command does.
  -- (No Visual <leader>ghr: VS Code's revert command reverts whole hunks, which would
  -- discard changes outside the selection.)
  vim.keymap.set("x", "<leader>ghs", function()
    local l1, l2 = vim.fn.line("v"), vim.fn.line(".")
    vscode.action("git.stageSelectedRanges", { range = { math.min(l1, l2) - 1, math.max(l1, l2) - 1 } })
    return "<Esc>"
  end, { expr = true, desc = "Stage selected lines" })

  local folds = {
    zc = { "editor.fold", "Collapse block" },
    zo = { "editor.unfold", "Expand block" },
    za = { "editor.toggleFold", "Toggle block folding" },
    zM = { "editor.foldAll", "Collapse all blocks" },
    zR = { "editor.unfoldAll", "Expand all blocks" },
  }
  for key, binding in pairs(folds) do
    vim.keymap.set("n", key, function()
      require("vscode").action(binding[1])
    end, { desc = binding[2] })
  end

  vim.keymap.set("n", "gh", function()
    require("vscode").action("editor.action.showHover", {
      args = { focus = "autoFocusImmediately" },
    })
  end, { desc = "Show and focus hover documentation" })
end

-- VS Code owns its editor layout; these window mappings are for terminal Neovim.
if not vim.g.vscode then
  -- Normal-mode Ctrl+Space: append after the cursor and open completions, like VS Code's
  -- Ctrl+Space (Visual Ctrl+Space keeps flash's incremental selection; plugins/flash.lua).
  vim.keymap.set("n", "<C-Space>", "a<Cmd>lua require('blink.cmp').show()<CR>", {
    desc = "Append and show completions",
  })

  -- Match VS Code's documentation shortcut (replaces Vim's Select-mode gh).
  vim.keymap.set("n", "gh", function()
    vim.lsp.buf.hover()
  end, { desc = "Show hover documentation" })

  -- Noice hides documentation on cursor movement, but not on Escape.
  -- In terminal Neovim, Ctrl+[ sends the same key code as Escape.
  for _, mode in ipairs({ "n", "i", "s" }) do
    local escape = vim.fn.maparg("<Esc>", mode, false, true)
    vim.keymap.set(mode, "<Esc>", function()
      vim.schedule(function()
        local docs = package.loaded["noice.lsp.docs"]
        if docs then
          docs.on_close()
        end
      end)
      -- Keep LazyVim's search clearing and snippet cancellation.
      return escape.callback and escape.callback() or "<Esc>"
    end, { expr = true, desc = "Escape, clear hlsearch, and dismiss documentation" })
  end

  local maximized_terminal
  vim.keymap.set({ "n", "t" }, "<S-Esc>", function()
    if maximized_terminal and maximized_terminal:buf_valid() then
      maximized_terminal:toggle()
    else
      maximized_terminal = Snacks.terminal.open(nil, {
        cwd = LazyVim.root(),
        count = 99, -- Separate from the regular Ctrl+/ terminal.
        win = { position = "float", width = 0, height = 0, border = "none" },
      })
    end
  end, { desc = "Toggle maximized terminal" })

  for _, key in ipairs({ "<C-~>", "<C-`>" }) do
    vim.keymap.set({ "n", "t" }, key, function()
      Snacks.terminal.focus(nil, { cwd = LazyVim.root() })
    end, { desc = "Toggle terminal (Root Dir)" })
  end

  for _, key in ipairs({ "<Up>", "<Down>", "<Left>", "<Right>" }) do
    vim.keymap.set("n", key, "<Nop>", { desc = "Arrow movement disabled in Normal mode" })
  end

  -- An editor window is a regular split showing a file (or a new, unnamed file). Not the
  -- explorer sidebar, quickfix, help, Noice, or terminals.
  local function is_editor(win)
    local buf = vim.api.nvim_win_get_buf(win)
    return vim.api.nvim_win_get_config(win).relative == "" and vim.bo[buf].buftype == ""
  end

  -- Run fn with win as the current window, without triggering autocmds (the explorer
  -- reacts to focus changes). Unlike nvim_win_call, this also uses win's :lcd directory.
  local function in_win(win, fn)
    local current = vim.api.nvim_get_current_win()
    if win == current then
      return pcall(fn)
    end
    vim.cmd("noautocmd call win_gotoid(" .. win .. ")")
    local result = { pcall(fn) }
    if vim.api.nvim_win_is_valid(current) then
      vim.cmd("noautocmd call win_gotoid(" .. current .. ")")
    end
    return unpack(result)
  end

  -- Save As for a buffer with no file name. Paths and Tab completion are relative to the
  -- editor window's working directory (it may have an :lcd), even while the explorer
  -- has focus.
  local function save_as(buf, win)
    local ok, name = in_win(win, function()
      return vim.fn.input("Save as: ", "", "file")
    end)
    if not ok or vim.trim(name) == "" then
      return false
    end
    -- File completion inserts escaped names ("some\ dir/"); unescape before resolving.
    -- Only expand a leading ~ here: collapsing ".." would ignore symlinks, so leave that
    -- to the filesystem.
    name = name:gsub("\\(.)", "%1")
    if name:sub(1, 2) == "~/" then
      local home = vim.uv.os_homedir()
      if not home or home == "" then
        vim.notify("Can't expand ~: no home directory. Enter a full path.", vim.log.levels.ERROR)
        return false
      end
      name = home .. name:sub(2)
    end
    if name:sub(1, 1) ~= "/" then
      name = vim.fn.getcwd(win) .. "/" .. name
    end
    local written, err = pcall(vim.api.nvim_buf_call, buf, function()
      vim.cmd.write(vim.fn.fnameescape(name))
    end)
    if not written then
      vim.notify(tostring(err), vim.log.levels.ERROR)
    end
    -- Declining "Overwrite existing file?" doesn't raise an error, so check it was saved.
    return written and not vim.bo[buf].modified
  end

  -- Ask about unsaved changes before closing a file. Snacks' own prompt can't save a
  -- buffer with no file name (E32), so this handles that with Save As.
  -- Returns "clean", "saved", "discard", or nil when cancelled.
  local function confirm_close(buf, win)
    if not vim.bo[buf].modified then
      return "clean"
    end
    local name = vim.api.nvim_buf_get_name(buf)
    local label = name == "" and "Untitled" or vim.fn.fnamemodify(name, ":~:.")
    local ok, choice = pcall(vim.fn.confirm, ("Save changes to %q?"):format(label), "&Yes\n&No\n&Cancel")
    if not ok or choice == 0 or choice == 3 then
      return nil
    elseif choice == 2 then
      return "discard"
    elseif name == "" then
      return save_as(buf, win) and "saved" or nil
    end
    local written, err = pcall(vim.api.nvim_buf_call, buf, function()
      vim.cmd.write()
    end)
    if not written then
      vim.notify(tostring(err), vim.log.levels.ERROR)
      return nil
    end
    -- Declining a prompt (e.g. "write anyway?" for a read-only file) doesn't raise an
    -- error, so check the buffer was actually saved before closing it.
    return not vim.bo[buf].modified and "saved" or nil
  end

  -- Run fn after the user chose to discard buf's changes. Clear the modified flag first
  -- so nothing prompts or autowrites the changes, and restore it if buf survives
  -- (e.g. quitting was cancelled at another buffer's prompt).
  local function discarding(buf, discard, fn)
    if discard then
      vim.bo[buf].modified = false
    end
    local ok, err = pcall(fn)
    if discard and vim.api.nvim_buf_is_loaded(buf) then
      vim.bo[buf].modified = true
    end
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
    end
  end

  vim.keymap.set("n", "<C-w>q", function()
    -- Like VS Code's Ctrl+W: act on the editor, even while a Snacks picker (e.g. the
    -- <leader>E explorer sidebar) has focus. The picker's main window is its editor.
    local target = vim.api.nvim_get_current_win()
    for _, picker in ipairs(Snacks.picker.get()) do
      if picker:is_focused() then
        target = picker.main
        if not (vim.api.nvim_win_is_valid(target) and is_editor(target)) then
          target = vim.tbl_filter(is_editor, vim.api.nvim_tabpage_list_wins(0))[1] or target
        end
        break
      end
    end

    -- In a tool window (quickfix, help, terminal, ...), just close that window.
    if not vim.api.nvim_win_is_valid(target) or not is_editor(target) then
      local current = vim.api.nvim_get_current_win()
      local splits = vim.tbl_filter(function(win)
        return vim.api.nvim_win_get_config(win).relative == ""
      end, vim.api.nvim_tabpage_list_wins(0))
      if #splits == 1 and splits[1] == current then
        -- It's the tab's only window: close the tab, or quit on the last tab.
        vim.cmd(#vim.api.nvim_list_tabpages() > 1 and "confirm tabclose" or "confirm qall")
      else
        local ok, err = pcall(vim.cmd.close)
        if not ok then
          vim.notify(tostring(err), vim.log.levels.ERROR)
        end
      end
      return
    end

    -- Count only editor windows, so the explorer or a quickfix list never takes over
    -- the screen when the last editor window would otherwise close.
    if #vim.tbl_filter(is_editor, vim.api.nvim_tabpage_list_wins(0)) > 1 then
      local ok, err = pcall(vim.api.nvim_win_close, target, false)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.ERROR)
      end
      return
    end

    local buf = vim.api.nvim_win_get_buf(target)
    -- Other open files, most recent first. Terminals and other non-file buffers never
    -- replace the closed file.
    local files = vim.tbl_filter(function(info)
      return info.bufnr ~= buf and vim.bo[info.bufnr].buftype == ""
    end, vim.fn.getbufinfo({ buflisted = 1 }))
    table.sort(files, function(a, b)
      return a.lastused > b.lastused
    end)

    if #files > 0 then
      -- Close the file everywhere it's shown (other splits and tabs too).
      local choice = confirm_close(buf, target)
      if not choice then
        return
      end
      discarding(buf, choice == "discard", function()
        -- Show another file in each window first, so Snacks.bufdelete never picks a
        -- terminal: that window's alternate file if it has one, else the most recent.
        for _, win in ipairs(vim.fn.win_findbuf(buf)) do
          local alt = vim.api.nvim_win_call(win, function()
            return vim.fn.bufnr("#")
          end)
          local usable = alt > 0 and alt ~= buf and vim.bo[alt].buflisted and vim.bo[alt].buftype == ""
          vim.api.nvim_win_set_buf(win, usable and alt or files[1].bufnr)
        end
        Snacks.bufdelete({ buf = buf, force = true })
      end)
    elseif #vim.api.nvim_list_tabpages() > 1 then
      -- Last file in this tab: close just the tab. With 'hidden' the buffer stays
      -- loaded, so nothing is lost and there's nothing to ask. Otherwise it's unloaded
      -- unless another tab shows it, so ask first (:confirm tabclose can't Save As).
      local tab = vim.api.nvim_get_current_tabpage()
      local elsewhere = vim.tbl_filter(function(win)
        return vim.api.nvim_win_get_tabpage(win) ~= tab
      end, vim.fn.win_findbuf(buf))
      -- A buffer's own 'bufhidden' overrides the global 'hidden'.
      local bufhidden = vim.bo[buf].bufhidden
      local unloads = #elsewhere == 0
        and (bufhidden == "" and not vim.o.hidden or vim.tbl_contains({ "unload", "delete", "wipe" }, bufhidden))
      local choice = "clean"
      if unloads then
        choice = confirm_close(buf, target)
      end
      if not choice then
        return
      end
      discarding(buf, choice == "discard", function()
        vim.cmd("confirm tabclose")
      end)
    else
      -- Last file: exit Neovim. :confirm qall handles named files itself, but can't save
      -- an unnamed one, so ask about that here first.
      local choice = "clean"
      if vim.bo[buf].modified and vim.api.nvim_buf_get_name(buf) == "" then
        choice = confirm_close(buf, target)
        if not choice then
          return
        end
      end
      discarding(buf, choice == "discard", function()
        vim.cmd("confirm qall")
      end)
    end
  end, { desc = "Close split, buffer, or Neovim" })

  vim.keymap.set("n", "<C-w><C-q>", "<Nop>", { desc = "Prevent accidental Ctrl-held quit" })

  local function definition_in(layout)
    vim.lsp.buf.definition({
      on_list = function(result)
        if #result.items == 0 then
          return
        end
        -- Open the layout only after the server has returned a destination.
        vim.cmd(layout)
        vim.fn.setqflist({}, " ", result)
        vim.cmd("cfirst")
      end,
    })
  end

  vim.keymap.set("n", "<C-w>gd", function()
    definition_in("vsplit")
  end, { desc = "Definition in vertical split" })
end
