-- Shortcuts. Those of a plugin are in its file. which-key and the cheatsheet show the texts.
local group, note = require("config.map").group, require("config.map").note

local map = group("Edit")
map({ "n", "v" }, "<leader>y", '"+y', "Copy to the clipboard")
map({ "n", "v" }, "<leader>Y", '"*Y', "Copy the line for middle-click")
map({ "n", "v" }, "<leader>d", '"_d', "Delete without copying")
map("x", "<leader>p", '"_dP', "Paste, and keep what was copied")
map("v", "J", ":m '>+1<CR>gv=gv", "Move lines down")
map("v", "K", ":m '<-2<CR>gv=gv", "Move lines up")
map("n", "<leader>o", "o<Esc>", "Add a line below")
map("n", "<leader>O", "O<Esc>", "Add a line above")
note("Edit", "gcc", "Turn the line into a comment, or back")

map = group("Code")
map("n", "<leader>e", vim.diagnostic.open_float, "Show the error on this line")
note("Code", "]d", "Next error")
note("Code", "[d", "Previous error")
note("Code", "K", "Explain what is under the cursor")
note("Code", "grn", "Rename everywhere")
note("Code", "gra", "Suggested fixes")
note("Code", "grr", "Where is it used?")
note("Code", "gO", "List everything in this file")

-- With the cursor staying in the middle
map = group("Move around")
map("n", "<C-d>", "<C-d>zz", "Half a page down")
map("n", "<C-u>", "<C-u>zz", "Half a page up")
map("n", "<Esc>", "<CMD>nohlsearch<CR>", "Clear search highlights")

map = group("Tabs")
map("n", "<leader>tn", "<CMD>tabnext<CR>", "Next tab")
map("n", "<leader>tp", "<CMD>tabprevious<CR>", "Previous tab")
map("n", "<leader>nt", "<CMD>tabnew<CR>", "New tab")

map = group("Splits")
map("n", "<C-h>", "<C-w>h", "Go to the left split")
map("n", "<C-j>", "<C-w>j", "Go to the split below")
map("n", "<C-k>", "<C-w>k", "Go to the split above")
map("n", "<C-l>", "<C-w>l", "Go to the right split")
note("Splits", "<C-w>v", "Split side by side")
note("Splits", "<C-w>s", "Split one above the other")
note("Splits", "<C-w>q", "Close the split")
