-- Show git-ignored files in the explorer (dimmed) and the file pickers.
return {
  "snacks.nvim",
  opts = { picker = { sources = { explorer = { ignored = true }, files = { ignored = true } } } },
}
