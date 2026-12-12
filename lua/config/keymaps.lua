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
  -- While a macro replays, move Neovim's own cursor instead: VS Code would only move it
  -- after the whole macro has run, so every repeat would act on the same line.
  for key, direction in pairs({ j = "down", k = "up" }) do
    vim.keymap.set("n", key, function()
      if vim.fn.reg_executing() ~= "" then
        vim.cmd("normal! " .. vim.v.count1 .. key)
        return
      end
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

  -- Terminal panel, like VS Code's: the Snacks terminals split at the bottom (not floating ones
  -- such as the maximized terminal or lazygit) are stacked there and shown/hidden together.
  -- Their order is a per-buffer rank: given in creation order, swapped by Ctrl+Shift+PageUp/Down.
  local last_rank = 0
  local function panel_terminals()
    local terms = vim.tbl_filter(function(term)
      local info = vim.b[term.buf].snacks_terminal
      return info and info.cmd == nil and term.opts.position == "bottom"
    end, Snacks.terminal.list())
    table.sort(terms, function(a, b)
      return a.id < b.id
    end)
    for _, term in ipairs(terms) do
      if not vim.b[term.buf].panel_rank then
        last_rank = last_rank + 1
        vim.b[term.buf].panel_rank = last_rank
      end
      -- After opening a bottom split, Snacks evens out the widths of all of them, as they'd
      -- be side by side. Stacked, that would only resize the windows next to the panel.
      term.equalize = function() end
    end
    table.sort(terms, function(a, b)
      return vim.b[a.buf].panel_rank < vim.b[b.buf].panel_rank
    end)
    return terms
  end

  -- The panel terminals shown in the current tab page.
  local function visible_panel_terminals()
    return vim.tbl_filter(function(term)
      return term:on_current_tab()
    end, panel_terminals())
  end

  local function visible_panel_wins()
    return vim.tbl_map(function(term)
      return term.win
    end, visible_panel_terminals())
  end

  local last_terminal ---@type snacks.win? Focused again when the panel reopens.

  -- The window (and Insert mode) the panel was opened from, so hiding it goes back there,
  -- the way VS Code returns focus to the editor.
  local return_to ---@type { win: integer, buf: integer, insert: boolean, cursor: integer[], at_eol: boolean }?
  local function leave_editor()
    if vim.b.snacks_terminal then
      return
    end
    local win = vim.api.nvim_get_current_win()
    local cursor = vim.api.nvim_win_get_cursor(win)
    return_to = {
      win = win,
      buf = vim.api.nvim_win_get_buf(win),
      insert = vim.api.nvim_get_mode().mode:sub(1, 1) == "i",
      cursor = cursor,
      at_eol = cursor[2] >= #vim.api.nvim_get_current_line(),
    }
  end

  local function return_to_editor(target)
    if not (target and vim.api.nvim_win_is_valid(target.win)) then
      return
    end
    vim.api.nvim_set_current_win(target.win)
    if target.insert then
      -- Deferred: leaving Terminal mode would otherwise cancel the startinsert.
      vim.schedule(function()
        if vim.api.nvim_get_current_win() ~= target.win then
          return
        end
        if target.at_eol then
          vim.cmd("startinsert!")
        else
          pcall(vim.api.nvim_win_set_cursor, target.win, target.cursor)
          vim.cmd.startinsert()
        end
      end)
    end
  end

  -- Hide the terminal in the current window if it's floating (the maximized terminal).
  local function hide_current_float()
    local buf = vim.api.nvim_get_current_buf()
    for _, term in ipairs(Snacks.terminal.list()) do
      if term.buf == buf and term.opts.position == "float" then
        term:hide()
      end
    end
  end

  -- Screen lines the visible panel spans, from the first terminal's winbar to the last
  -- terminal's bottom line (nil if hidden). Looks at the windows themselves: while Snacks
  -- hides a terminal, it has already forgotten its window when WinClosed runs.
  local function is_panel_win(win)
    return vim.w[win].snacks_win ~= nil
      and vim.b[vim.api.nvim_win_get_buf(win)].panel_rank ~= nil
      and vim.api.nvim_win_get_config(win).relative == ""
  end

  local function panel_span()
    local top, bottom
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if is_panel_win(win) then
        local info = vim.fn.getwininfo(win)[1]
        local first, last = info.winrow - info.winbar, info.winrow + info.height - 1
        top, bottom = math.min(top or first, first), math.max(bottom or last, last)
      end
    end
    return top and bottom - top + 1
  end

  -- The panel's height, kept when terminals are added, closed or moved and across hide/show,
  -- so it only changes when you resize it yourself (like VS Code's panel).
  local panel_lines ---@type integer?
  local capped_lines ---@type integer? The smaller height used when the screen was too small.
  local function remember_panel_height()
    local span = panel_span()
    if span and span ~= capped_lines then
      panel_lines = span
    end
  end

  -- A window whose height is that of the layout frame just above win (the editor windows
  -- over the panel), or nil.
  local function window_above(win)
    local function find(node)
      if node[1] == "leaf" then
        return nil
      end
      for i, child in ipairs(node[2]) do
        if child[1] == "leaf" and child[2] == win then
          local frame = node[1] == "col" and node[2][i - 1]
          if frame and frame[1] == "leaf" then
            return frame[2]
          end
          -- Editor windows side by side: any of them sets the height of the whole row.
          for _, sibling in ipairs(frame and frame[1] == "row" and frame[2] or {}) do
            if sibling[1] == "leaf" then
              return sibling[2]
            end
          end
          return false
        end
        local found = find(child)
        if found ~= nil then
          return found
        end
      end
    end
    return find(vim.fn.winlayout()) or nil
  end

  -- With 'equalalways', each split or close also evens out window sizes. While fn shows or
  -- rearranges panel terminals, allow that only for widths, and keep the other windows
  -- (e.g. editor splits you sized, the explorer) out of it.
  local layout_busy = 0 -- > 0 while keep_layout runs (see the WinEnter autocmd).
  local function keep_layout(fn)
    layout_busy = layout_busy + 1
    local eadirection = vim.o.eadirection
    vim.o.eadirection = "hor"
    local panel = {} ---@type table<integer, boolean>
    for _, win in ipairs(visible_panel_wins()) do
      panel[win] = true
    end
    local winfixwidth = {} ---@type table<integer, boolean>
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if not panel[win] and vim.api.nvim_win_get_config(win).relative == "" then
        winfixwidth[win] = vim.wo[win].winfixwidth
        vim.wo[win].winfixwidth = true
      end
    end
    local ok, err = pcall(fn)
    for win, fixed in pairs(winfixwidth) do
      if vim.api.nvim_win_is_valid(win) then
        vim.wo[win].winfixwidth = fixed
      end
    end
    vim.o.eadirection = eadirection
    layout_busy = layout_busy - 1
    if not ok then
      error(err, 0)
    end
  end

  -- Snacks puts each new split terminal to the right of the first one; instead stack them
  -- top to bottom in panel order (like tmux's split-window -v), and split the panel's
  -- height evenly between them.
  local function arrange_panel()
    local wins = visible_panel_wins()
    panel_lines = panel_lines or panel_span() -- First time: the height Snacks gives one terminal.
    if #wins == 0 then
      return
    end
    keep_layout(function()
      for i = 2, #wins do
        vim.fn.win_splitmove(wins[i], wins[i - 1], { vertical = false, rightbelow = true })
      end
      -- Resizing a window takes lines from (or gives them to) the windows below it first.
      -- So resize the editor window just above the panel to put the editor/panel boundary
      -- back, then resize the terminals from the top so they share the panel evenly.
      -- (Heights here include the winbar, like nvim_win_set_height. Snacks gives its splits
      -- 'winfixheight', which would stop lines moving between them, so lift it meanwhile.)
      for _, win in ipairs(wins) do
        vim.wo[win].winfixheight = false
      end
      local ok, err = pcall(function()
        local above = window_above(wins[1])
        local lines = panel_lines
        if above then
          local above_height = vim.api.nvim_win_get_height(above)
          -- If the screen got smaller, still leave the editor a few lines (but keep wanting
          -- the full height for when it grows back).
          lines = math.min(lines, panel_span() + above_height - math.min(above_height, 5))
          vim.api.nvim_win_set_height(above, math.max(above_height + panel_span() - lines, 1))
        end
        capped_lines = lines < panel_lines and panel_span() or nil
        lines = panel_span() - (#wins - 1) -- Minus the separator lines between terminals.
        for i = 1, #wins - 1 do -- The last one gets whatever is left.
          local height = math.floor(lines / #wins) + (i <= lines % #wins and 1 or 0)
          vim.api.nvim_win_set_height(wins[i], math.max(height, 1))
        end
      end)
      for _, win in ipairs(wins) do
        if vim.api.nvim_win_is_valid(win) then
          vim.wo[win].winfixheight = true
        end
      end
      if not ok then
        error(err, 0)
      end
    end)
  end

  -- Show all panel terminals in the current tab page, stacked. There's one panel: if it's
  -- open in another tab page, it moves here.
  local function show_panel()
    remember_panel_height()
    local terms = panel_terminals()
    keep_layout(function()
      for _, term in ipairs(terms) do
        if term:win_valid() and not term:on_current_tab() then
          term:hide()
        end
        term:show()
      end
      arrange_panel()
    end)
    return terms
  end

  -- When a panel terminal's window closes on its own (exit, :q, q), close the gap: remember
  -- the panel's height before the first window of a batch goes, restack the rest after.
  local group = vim.api.nvim_create_augroup("terminal_panel", { clear = true })
  local restack_pending = false
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
      local win = tonumber(args.match)
      if restack_pending or not (win and vim.api.nvim_win_is_valid(win) and is_panel_win(win)) then
        return
      end
      restack_pending = true
      local tab = vim.api.nvim_win_get_tabpage(win)
      if tab == vim.api.nvim_get_current_tabpage() then
        remember_panel_height()
      end
      vim.schedule(function()
        restack_pending = false
        -- Restack in the tab page the window was in; the panel may be open in another one.
        -- (Through that tab's current window, so its focus doesn't change.)
        if vim.api.nvim_tabpage_is_valid(tab) then
          pcall(vim.api.nvim_win_call, vim.api.nvim_tabpage_get_win(tab), arrange_panel)
        end
      end)
    end,
  })

  -- Forget where the panel was opened from once you move to another window some other way
  -- (mouse, Ctrl+K, ...), so Ctrl+` doesn't take you back somewhere stale. Not while the
  -- panel is being shown: Snacks opens a terminal's window with the current buffer in it
  -- first, which would look like entering an editor window.
  vim.api.nvim_create_autocmd("WinEnter", {
    group = group,
    callback = function()
      if layout_busy == 0 and not vim.b.snacks_terminal and vim.api.nvim_win_get_config(0).relative == "" then
        return_to = nil
      end
    end,
  })

  -- Snacks can't close the last window. Before hiding the terminals of a tab page that has
  -- no other window, open one with the file the panel was opened from (or the alternate
  -- file, or an empty one).
  -- Returns true if it had to.
  local function keep_a_window(target)
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.api.nvim_win_get_config(win).relative == "" and not vim.b[buf].snacks_terminal then
        return false
      end
    end
    local alternate = vim.fn.bufnr("#")
    local buf = target and vim.api.nvim_buf_is_valid(target.buf) and target.buf
      or alternate > 0 and vim.bo[alternate].buflisted and not vim.b[alternate].snacks_terminal and alternate
      or nil
    -- noautocmd: don't let the terminal (shown in the new window at first) start Terminal mode.
    vim.cmd("noautocmd topleft split")
    if buf then
      vim.api.nvim_win_set_buf(0, buf)
    else
      vim.cmd.enew()
    end
    return true
  end

  -- Ctrl+`: from a terminal, hide the panel and go back; otherwise open it (or move focus to
  -- it if it's already visible) on the terminal used last. Works in every mode, like VS Code.
  local function toggle_terminal()
    if vim.b.snacks_terminal then
      local target = return_to -- Hiding enters another window, which clears return_to.
      remember_panel_height()
      local buf = vim.api.nvim_get_current_buf()
      local terms = panel_terminals()
      for _, term in ipairs(terms) do
        if term.buf == buf then
          last_terminal = term
        end
      end
      hide_current_float()
      local only_terminals = keep_a_window(target)
      for _, term in ipairs(terms) do
        term:hide()
      end
      if only_terminals then
        -- The terminals filled the screen (e.g. after :only); don't keep that as the panel
        -- height, start over from the default next time.
        panel_lines = nil
      end
      return_to_editor(target)
      return
    end
    leave_editor()
    local terms = show_panel()
    if #terms == 0 then
      keep_layout(function()
        last_terminal = Snacks.terminal.get(nil, { cwd = LazyVim.root(), count = 1 })
        arrange_panel()
      end)
      return
    end
    local target = vim.tbl_contains(terms, last_terminal) and last_terminal or terms[#terms]
    target:focus()
  end

  -- The directory the shell in a terminal is in now (it may have cd'd since it started).
  -- Falls back to where it started (e.g. if that directory was deleted since).
  local function terminal_cwd(buf)
    local pid = vim.b[buf].terminal_job_pid
    local cwd = pid and vim.uv.fs_readlink(("/proc/%d/cwd"):format(pid))
    if cwd and vim.fn.isdirectory(cwd) == 1 then
      return cwd
    end
    return vim.b[buf].snacks_terminal.cwd
  end

  -- Ctrl+Shift+` (Ctrl+~): open another terminal below the others and focus it, like
  -- VS Code's "New Terminal". From a terminal, it starts in the directory that shell is in;
  -- otherwise in dir (default: the project root).
  local function new_terminal(dir)
    local in_terminal = vim.b.snacks_terminal ~= nil
    local cwd = in_terminal and terminal_cwd(vim.api.nvim_get_current_buf()) or dir or LazyVim.root()
    if in_terminal then
      hide_current_float()
    else
      leave_editor()
    end
    show_panel()
    -- Snacks tells terminals apart by directory and count (shown in the winbar as "count:");
    -- use a count no other terminal has, so every number is unique.
    local used = {} ---@type table<integer, boolean>
    for _, term in ipairs(Snacks.terminal.list()) do
      used[vim.b[term.buf].snacks_terminal.id] = true
    end
    local count = 1
    while used[count] do
      count = count + 1
    end
    keep_layout(function()
      last_terminal = Snacks.terminal.get(nil, { cwd = cwd, count = count })
      arrange_panel()
    end)
    last_terminal:focus()
  end

  -- LazyVim's Ctrl+/ and <leader>ft toggle a single terminal; make them toggle the panel too,
  -- and <leader>fT open a panel terminal in the current directory. (Its Terminal-mode Ctrl+/
  -- that hides just the current terminal is turned off in plugins/terminal.lua.)
  vim.keymap.set({ "n", "i", "x", "s", "t" }, "<C-`>", toggle_terminal, { desc = "Toggle terminal panel" })
  vim.keymap.set({ "n", "t" }, "<C-/>", toggle_terminal, { desc = "Toggle terminal panel" })
  vim.keymap.set({ "n", "t" }, "<C-_>", toggle_terminal, { desc = "which_key_ignore" })
  vim.keymap.set("n", "<leader>ft", toggle_terminal, { desc = "Toggle terminal panel" })
  vim.keymap.set("n", "<leader>fT", function()
    new_terminal(vim.fn.getcwd())
  end, { desc = "New terminal (cwd)" })
  vim.keymap.set({ "n", "t" }, "<C-~>", function()
    new_terminal()
  end, { desc = "New terminal" })

  -- The visible panel terminals and the position of the current one, if one is focused.
  local function current_panel_terminal()
    local buf = vim.api.nvim_get_current_buf()
    local terms = visible_panel_terminals()
    for i, term in ipairs(terms) do
      if term.buf == buf then
        return terms, i
      end
    end
  end

  -- Ctrl+PageUp/PageDown: focus the previous/next terminal, wrapping around, like VS Code.
  local function focus_terminal(offset)
    local terms, i = current_panel_terminal()
    if not i then
      return
    end
    last_terminal = terms[(i - 1 + offset) % #terms + 1]
    last_terminal:focus()
  end

  -- Ctrl+Shift+PageUp/PageDown: move the current terminal up/down in the panel.
  local function move_terminal(offset)
    local terms, i = current_panel_terminal()
    if not (i and terms[i + offset]) then
      return
    end
    local terminal_mode = vim.api.nvim_get_mode().mode == "t"
    local this, other = vim.b[terms[i].buf], vim.b[terms[i + offset].buf]
    this.panel_rank, other.panel_rank = other.panel_rank, this.panel_rank
    remember_panel_height()
    arrange_panel()
    terms[i]:focus()
    if terminal_mode then
      vim.cmd.startinsert()
    end
  end

  -- These act only in a panel terminal; elsewhere the keys keep their usual meaning (in other
  -- terminals they go to the program, in Normal mode Ctrl+PageUp/PageDown switch tab pages).
  for lhs, action in pairs({
    ["<C-PageUp>"] = { focus_terminal, -1, "Focus previous terminal" },
    ["<C-PageDown>"] = { focus_terminal, 1, "Focus next terminal" },
    ["<C-S-PageUp>"] = { move_terminal, -1, "Move terminal up" },
    ["<C-S-PageDown>"] = { move_terminal, 1, "Move terminal down" },
  }) do
    vim.keymap.set({ "n", "t" }, lhs, function()
      if not current_panel_terminal() then
        return lhs
      end
      -- Expression mappings can't change windows, so act right after.
      vim.schedule(function()
        action[1](action[2])
      end)
      return ""
    end, { expr = true, desc = action[3] })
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

-- Normal-mode Esc also clears Neovim's built-in multicursors (Q, zq, ...), like it clears
-- multicursor.nvim's. Their own key, Ctrl-L, is LazyVim's "go to right window".
-- Wraps the Esc mapping set above (LazyVim's search clearing etc. keeps working).
do
  local escape = vim.fn.maparg("<Esc>", "n", false, true)
  local multicursor = vim.api.nvim_create_namespace("nvim.multicursor")
  vim.keymap.set("n", "<Esc>", function()
    vim.api.nvim_buf_clear_namespace(0, multicursor, 0, -1)
    if escape.callback then
      return escape.callback()
    end
    return escape.rhs and vim.api.nvim_replace_termcodes(escape.rhs, true, true, true) or "<Esc>"
  end, { expr = true, desc = (escape.desc or "Escape") .. ", clear multicursors" })
end
