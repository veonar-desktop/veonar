vim.pack.add({ "https://github.com/jiaoshijie/undotree.git" })

require("undotree").setup()
require("config.map").group("Edit")("n", "<leader>u", require("undotree").toggle, "Undo history")
