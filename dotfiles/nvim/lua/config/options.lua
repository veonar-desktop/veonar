vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes:1"

-- How long a pause is, for example until an error shows up
vim.o.updatetime = 500

vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 4

-- Undo also works after closing a file
vim.o.undofile = true
vim.o.undodir = vim.fn.stdpath("data") .. "/undodir"
vim.fn.mkdir(vim.o.undodir, "p")

vim.o.swapfile = false
