vim.pack.add({"https://github.com/lukas-reineke/indent-blankline.nvim"})

local ok, ibl = pcall(require, "ibl")
if not ok then return end

ibl.setup({
  indent = {
    char = "│",
  },
  scope = {
    enabled = true,
  },
})
