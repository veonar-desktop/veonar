-- File tree on the right. Only what differs from the defaults; inside it, "?" shows the keys.
vim.pack.add({
  { src = "https://github.com/nvim-neo-tree/neo-tree.nvim", version = vim.version.range("3") },
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/MunifTanjim/nui.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
})

require("neo-tree").setup({
  close_if_last_window = true,
  default_component_configs = {
    icon = { folder_empty = "󰜌" },
    git_status = { symbols = { added = "", modified = "" } },
    -- Columns that appear when the window is wide enough
    type = { required_width = 122 },
    created = { enabled = true, required_width = 110 },
  },
  window = {
    position = "right",
    width = 30,
    mappings = {
      ["b"] = "rename_basename",
      ["i"] = "show_file_details",
    },
  },
  filesystem = {
    -- Show hidden and ignored files, only dimmed
    filtered_items = { visible = true, hide_dotfiles = false },
    hijack_netrw_behavior = "disabled", -- Oil opens folders
    window = {
      mappings = {
        ["l"] = "open",
        ["h"] = "close_node",
      },
      fuzzy_finder_mappings = { ["<esc>"] = "close" },
    },
  },
  buffers = { show_unloaded = true },
  git_status = { window = { position = "float" } },
})

local M = {}

M.smart_toggle = function()
  local manager = require("neo-tree.sources.manager")
  local renderer = require("neo-tree.ui.renderer")
  local state = manager.get_state("filesystem")
  local is_open = renderer.window_exists(state)

  if is_open then
    if vim.bo.filetype == "neo-tree" then
      vim.cmd("Neotree close")
    else
      vim.cmd("Neotree focus")
    end
  else
    vim.cmd("Neotree focus")
  end
end

require("config.map").group("Files")("n", "\\", M.smart_toggle, "File tree (? shows its keys)")

return M
