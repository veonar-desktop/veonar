vim.pack.add({ "https://github.com/ellisonleao/gruvbox.nvim.git" })

require("gruvbox").setup({ transparent_mode = true })

vim.o.background = "dark"
vim.cmd.colorscheme("gruvbox")
