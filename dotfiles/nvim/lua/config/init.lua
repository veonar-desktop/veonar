-- Veonar's defaults. Your own settings go into ~/.config/veonar/nvim.lua.
require('config.options')
require('config.plugins')
require('config.keymaps')
require('config.lsp')

-- Last, so it wins over everything above. If it has an error, Neovim shows it and the
-- defaults stay.
local own = vim.fs.normalize("~/.config/veonar/nvim.lua")
if vim.uv.fs_stat(own) then dofile(own) end
