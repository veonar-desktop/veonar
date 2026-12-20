-- Sets shortcuts that the cheatsheet (SUPER + /) shows in a group:
--
--   local map = require("config.map").group("Tabs")
--   map("n", "<leader>tn", "<CMD>tabnext<CR>", "Next tab")
--
-- Those set without it, with vim.keymap.set and a desc, are listed as "Your own".
local M = { list = {} }

function M.group(name)
  return function(mode, key, action, desc)
    vim.keymap.set(mode, key, action, { desc = desc })
    table.insert(M.list, { group = name, mode = mode, key = key, desc = desc })
  end
end

-- Only lists a shortcut: for those that Neovim or a plugin sets
function M.note(name, key, desc) table.insert(M.list, { group = name, key = key, desc = desc }) end

return M
