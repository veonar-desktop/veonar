-- Shows what can follow after you press the first key of a shortcut
vim.pack.add({ "https://github.com/folke/which-key.nvim.git" })

require("which-key").setup()
require("which-key").add({
  { "<leader>f", group = "Find" },
  { "<leader>t", group = "Tabs" },
})
