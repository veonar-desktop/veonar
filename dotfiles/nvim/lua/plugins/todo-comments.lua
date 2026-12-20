-- Highlights TODO:, FIX:, NOTE: and the like in comments
vim.pack.add({
  "https://github.com/folke/todo-comments.nvim",
  "https://github.com/nvim-lua/plenary.nvim",
})

require("todo-comments").setup()
