vim.pack.add({{src = "https://github.com/ThePrimeagen/harpoon.git", version = "harpoon2"}, "https://github.com/nvim-lua/plenary.nvim.git"})

local harpoon = require('harpoon')

harpoon:setup()

-- local telescope_conf = require("telescope.config").values
--
-- function harpoon_toggle_telescope(harpoon_files)
--   local file_paths = {}
--   for _, item in ipairs(harpoon_files.items) do
--     table.insert(file_paths, item.value)
--   end
--
--   require("telescope.pickers").new({}, {
--     prompt_title = "Harpoon",
--     finder = require("telescope.finders").new_table({
--       results = file_paths,
--     }),
--     previewer = telescope_conf.file_previewer({}),
--     sorter = telescope_conf.generic_sorter({}),
--   }):find()
-- end
-- local harpoon_toggle_telescope = require('scripts.harpoon_toggle_telescope').toggle_telescope

local harpoon = require("harpoon")
vim.keymap.set("n", "<leader>ha", function() harpoon:list():add() end)
vim.keymap.set("n", "<leader>he", function() harpoon.ui:toggle_quick_menu(harpoon:list()) end)
-- vim.keymap.set("n", "<leader>fl", function() harpoon_toggle_telescope(harpoon:list()) end, { desc = "Open harpoon window" })
vim.keymap.set("n", "<leader>hp", function() harpoon:list():prev() end)
vim.keymap.set("n", "<leader>hn", function() harpoon:list():next() end)

