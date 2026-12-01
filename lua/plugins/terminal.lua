-- LazyVim maps Ctrl+L in Snacks split terminals to "go to right window" (floating
-- terminals pass it through). Send it to the shell instead, so it clears the screen
-- like in a normal terminal. Ctrl+H/J/K keep LazyVim's window navigation.
return {
  "snacks.nvim",
  opts = {
    terminal = {
      win = {
        keys = {
          nav_l = false,
          -- Ctrl+/ toggles the whole terminal panel instead (config/keymaps.lua).
          hide_slash = false,
          hide_underscore = false,
        },
      },
    },
  },
}
