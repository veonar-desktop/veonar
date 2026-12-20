-- Folders as text: rename, move and delete files by editing lines, then :w. "g?" shows the keys.
vim.pack.add({ "https://github.com/stevearc/oil.nvim.git" })

require("oil").setup({
  columns = { "icon", "permissions", "size", "mtime" },
  view_options = { show_hidden = true },
  keymaps = {
    -- These move between splits, here too
    ["<C-h>"] = false,
    ["<C-l>"] = false,
    ["<C-x>"] = { "actions.select", opts = { horizontal = true }, desc = "Open in a horizontal split" },
    ["<F5>"] = "actions.refresh",
  },
})

require("config.map").group("Files")("n", "-", "<CMD>Oil<CR>", "Open the folder of this file (g? shows its keys)")
