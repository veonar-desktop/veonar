-- Finds files, text and more with fzf. Inside it, F1 shows the keys.
vim.pack.add({
  "https://github.com/ibhagwan/fzf-lua",
  "https://github.com/nvim-tree/nvim-web-devicons",
})

local fzf = require("fzf-lua")
fzf.setup()

local find = require("config.map").group("Find")
local function map(key, what, desc) find("n", "<leader>f" .. key, what, desc) end
map("f", fzf.files, "Find files")
map("g", fzf.live_grep, "Find text in all files")
map("w", fzf.grep_cword, "Find the word under the cursor")
map("b", fzf.buffers, "Find open files")
map("r", fzf.oldfiles, "Find recent files")
map("k", fzf.keymaps, "Find shortcuts")
map("h", fzf.helptags, "Find help")
