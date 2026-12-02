if vim.g.vscode then
  return {}
end

return {
  {
    "saghen/blink.cmp",
    init = function()
      -- Insert-mode Shift+Tab removes one indent level from the line, like VS Code, instead
      -- of adding spaces like Tab. blink.cmp falls back to this when no suggestion or snippet
      -- takes the key, and it's also what runs while a macro is recorded or played (blink is
      -- off then) or before blink has loaded. <C-g>U stops Ctrl+D from deleting all the indent
      -- when typed right after "0" or "^". (Select mode keeps Neovim's default snippet key.)
      vim.keymap.set("i", "<S-Tab>", function()
        if vim.snippet.active({ direction = -1 }) then
          return "<Cmd>lua vim.snippet.jump(-1)<CR>"
        end
        return "<C-g>U<C-d>"
      end, { expr = true, silent = true, desc = "Remove one indent level (like VS Code)" })
    end,
    opts = {
      keymap = {
        -- Same as VS Code: Enter inserts a newline, Tab accepts (the first item if none is
        -- selected), Ctrl+Space opens the list or toggles its documentation.
        ["<CR>"] = { "fallback" },
        ["<C-y>"] = { "fallback" },
        ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<Tab>"] = { "select_and_accept", "snippet_forward", "fallback" },
        -- Shift+Tab like VS Code too: accept a suggestion, else go back in a snippet, else
        -- remove one indent level (the Insert-mode <S-Tab> mapping in init above).
        ["<S-Tab>"] = { "select_and_accept", "snippet_backward", "fallback" },
        ["<C-d>"] = { "scroll_documentation_down", "fallback" },
        ["<C-u>"] = { "scroll_documentation_up", "fallback" },
      },
      completion = {
        -- Browsing suggestions must not change the buffer before Tab.
        list = { selection = { auto_insert = false } },
      },
    },
  },
  {
    "folke/noice.nvim",
    keys = {
      {
        "<C-d>",
        function()
          if not require("noice.lsp").scroll(4) then
            return "<C-d>"
          end
        end,
        mode = { "n", "i", "s" },
        expr = true,
        silent = true,
        desc = "Scroll documentation down",
      },
      {
        "<C-u>",
        function()
          if not require("noice.lsp").scroll(-4) then
            return "<C-u>"
          end
        end,
        mode = { "n", "i", "s" },
        expr = true,
        silent = true,
        desc = "Scroll documentation up",
      },
    },
  },
}
