-- Better colors for code. Neovim does the coloring, this brings the languages. They are
-- downloaded and compiled once, in the background.
local languages = {
  "bash", "css", "diff", "dockerfile", "go", "gomod", "html", "javascript", "json", "python",
  "toml", "typescript", "yaml",
}

-- A new version of the plugin needs new versions of the languages
vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
      vim.schedule(function() require("nvim-treesitter").update() end)
    end
  end,
})

vim.pack.add({ "https://github.com/nvim-treesitter/nvim-treesitter" })

-- Not in scripts, and only where they can be compiled
if #vim.api.nvim_list_uis() > 0 and vim.fn.executable("tree-sitter") == 1 and vim.fn.executable("cc") == 1 then
  require("nvim-treesitter").install(languages)
end

-- Fails for languages that aren't there: those keep the simple colors
vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})
