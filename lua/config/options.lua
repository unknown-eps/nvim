-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.opt.background = "light"
-- Copy ordinary yanks via TextYankPost, without sharing deletes/changes.
-- Use "+p to paste from the system clipboard explicitly.
vim.opt.clipboard = ""
vim.opt.undofile = false -- Keep undo history in memory, not across restarts.

if vim.g.vscode then
  -- Wait indefinitely for mapping suffixes, e.g. Ctrl+w followed by q.
  vim.opt.timeout = false
  vim.opt.laststatus = 2
  vim.opt.statusline = "NORMAL"
  vim.opt.showmode = false -- The explicit statusline label covers every mode.
  -- Use the extension's clipboard bridge, not terminal escape sequences.
  if not vim.g.vscode_clipboard then
    vim.cmd("runtime vscode/clipboard.lua")
  end
  vim.g.clipboard = vim.g.vscode_clipboard
elseif vim.fn.executable("wl-copy") == 0 and vim.fn.executable("xclip") == 0 and vim.fn.executable("xsel") == 0 then
  -- WezTerm/tmux support OSC 52 copying, but not external clipboard reads.
  local clipboard = { {}, "v" }
  local function copy(register)
    local osc52 = require("vim.ui.clipboard.osc52").copy(register)
    return function(lines, regtype)
      clipboard = { vim.deepcopy(lines), regtype }
      osc52(lines, regtype)
    end
  end
  local function paste()
    return clipboard
  end
  vim.g.clipboard = {
    name = "OSC 52 (WezTerm/tmux)",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end

-- Images in tmux: Snacks asks tmux for the outer terminal, gets WezTerm's TERM
-- (xterm-256color), and decides images aren't supported. Tell it it's WezTerm.
if vim.env.TMUX and not vim.env.SNACKS_WEZTERM then
  local client = vim.fn.system({ "tmux", "display-message", "-p", "#{client_termtype}" })
  if client:find("^WezTerm") then
    vim.env.SNACKS_WEZTERM = "1"
  end
end
