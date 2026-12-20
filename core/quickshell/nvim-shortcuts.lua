-- Prints Neovim's shortcuts as JSON, for modules/Cheatsheet.qml:
--
--   nvim --headless -i NONE --cmd "luafile nvim-shortcuts.lua"
--
-- It loads the user's real configuration, but installs and changes nothing.

local function finish(result)
  io.stdout:write(vim.json.encode(result), "\n")
  io.stdout:flush()
  os.exit(0)
end

-- Only load plugins. The real function would also install missing ones.
vim.pack.add = function(specs)
  for _, spec in ipairs(specs) do
    local src = type(spec) == "table" and spec.src or spec
    local name = type(spec) == "table" and spec.name or src:gsub("%.git$", ""):match("[^/]+$")
    if not vim.uv.fs_stat(vim.fn.stdpath("data") .. "/site/pack/core/opt/" .. name) then
      finish({ missing = name })
    end
    vim.cmd.packadd({ name, bang = vim.v.vim_did_init == 0 })
  end
end

local modes = { "n", "x", "i" }
local function each_key(action)
  for _, mode in ipairs(modes) do
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do action(mode .. " " .. map.lhsraw, map, mode) end
  end
end

-- Neovim's own are set before this file runs
local builtin = {}
each_key(function(id, map) builtin[id] = map.desc or "" end)

vim.api.nvim_create_autocmd("VimEnter", {
  callback = vim.schedule_wrap(function()
    local rows, listed = {}, {}
    local function add(group, desc, lhsraw, mode)
      rows[#rows + 1] = { group = group, desc = desc, key = vim.fn.keytrans(lhsraw), mode = mode }
    end

    -- Veonar's, in the order of its configuration
    local ours = package.loaded["config.map"]
    for _, row in ipairs(ours and ours.list or {}) do
      if not row.mode then
        add(row.group, row.desc, vim.api.nvim_replace_termcodes(row.key, true, true, true), "n")
      else
        local shown = false
        for _, mode in ipairs(type(row.mode) == "table" and row.mode or { row.mode }) do
          if mode == "v" then mode = "x" end
          local now = vim.fn.maparg(row.key, mode, false, true)
          -- The user may have changed or removed it
          if now.desc == row.desc then
            listed[mode .. " " .. now.lhsraw] = true
            if not shown then add(row.group, row.desc, now.lhsraw, mode) end
            shown = true
          end
        end
      end
    end

    -- Everything else with a description: the user's
    each_key(function(id, map, mode)
      if map.desc and map.desc ~= builtin[id] and not listed[id] and not map.lhs:find("^<Plug>") then
        add("Your own", map.desc, map.lhsraw, mode)
      end
    end)
    finish({ rows = rows })
  end),
})
