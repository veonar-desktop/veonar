-- actions.lua — keybind actions that need real logic. Used in config.lua with the "fn" token:
--     { "ALT + Q", "fn", actions.toggle_special_off }

local A = {}

-- Hides the magic workspace that is open on the focused monitor, if there is one.
function A.toggle_special_off()
  local special = hl.get_active_special_workspace()
  if not special then return end

  local name = (special.name or ""):gsub("^special:", "")   -- toggle_special wants the bare name
  if name == "" then return end
  hl.dispatch(hl.dsp.workspace.toggle_special(name))
end

-- Moves the current workspace to the next monitor, and from the last one back to the first.
function A.move_workspace_to_other_monitor()
  local monitors = hl.get_monitors()   -- only the ones in use
  local current = hl.get_active_monitor()
  if not monitors or #monitors <= 1 or not current then return end

  for i, monitor in ipairs(monitors) do
    if monitor.name == current.name then
      local target = monitors[i % #monitors + 1]
      hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
      -- only a message: it must never get in the way of the move
      pcall(function()
        hl.notification.create({ text = "Workspace moved to " .. target.name, timeout = 2000 })
      end)
      return
    end
  end
end

return A
