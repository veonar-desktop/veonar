-- Initialize plugins
-- lua/plugins next to this file, not stdpath("config"): Veonar's defaults can also be loaded
-- from outside ~/.config/nvim.
local this_file = vim.fs.normalize(debug.getinfo(1, "S").source:sub(2))
local plugin_dir = vim.fs.dirname(vim.fs.dirname(this_file)) .. "/plugins"

for name, type in vim.fs.dir(plugin_dir) do
  if type == "file" and name:match("%.lua$") then
    require("plugins." .. name:gsub("%.lua$", ""))
  end
end
