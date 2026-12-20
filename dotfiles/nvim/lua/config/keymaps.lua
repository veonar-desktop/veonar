vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Show diagnostic float" })

-- reset search fix
vim.keymap.set('n', '<ESC>', '<CMD>nohlsearch<Cr>')

-- tab controls
vim.keymap.set('n', '<leader>tn', '<CMD>tabnext<Cr>')
vim.keymap.set('n', '<leader>tp', '<CMD>tabprevious<Cr>')
vim.keymap.set('n', '<leader>nt', '<CMD>tabnew<Cr>')

-- re-source
vim.keymap.set("n", "<leader>ss", function()
  vim.cmd("source " .. vim.fn.stdpath("config") .. "/init.lua")
  vim.notify("Config reloaded!")
end, { desc = "Re-source init.lua" })

-- split movement
vim.keymap.set('n', '<C-h>', '<C-w>h', { desc = 'Move to left split' })
vim.keymap.set('n', '<C-j>', '<C-w>j', { desc = 'Move to bottom split' })
vim.keymap.set('n', '<C-k>', '<C-w>k', { desc = 'Move to top split' })
vim.keymap.set('n', '<C-l>', '<C-w>l', { desc = 'Move to right split' })

-- plugins
vim.keymap.set("n", "\\", function()
  require("plugins.neo-tree").smart_toggle()
end, { desc = "Toggle/focus Neo-tree" })

vim.keymap.set('n', '<leader>u', require('undotree').toggle, { noremap = true, silent = true })

-- move lines
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv")

-- keep me centered
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")

-- add new lines without entering insert mode
vim.keymap.set("n", "<leader>o", "o<esc>", { desc = "add a new line under" })
vim.keymap.set("n", "<leader>O", "O<esc>", { desc = "add a new line above" })

-- qol
vim.keymap.set("x", "<leader>p", "\"_dP", { desc = 'paste without changing the buffer' })

vim.keymap.set("n", "<leader>y", "\"+y", { desc = 'copy to clipboard prefix the buffer' })
vim.keymap.set("v", "<leader>y", "\"+y", { desc = 'copy the selection to clipboard the buffer' })
vim.keymap.set("n", "<leader>Y", "\"*Y", { desc = 'copy to primary buffer prefix' })
vim.keymap.set("v", "<leader>Y", "\"*Y", { desc = 'copy the selection to primary buffer' })

vim.keymap.set("n", "<leader>d", "\"_d", { desc = 'delete without changing the buffer prefix' })
vim.keymap.set("v", "<leader>d", "\"_d", { desc = 'delete the selection without changing the buffer' })
