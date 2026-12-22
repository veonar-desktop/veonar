-- terminal.lua — the command that opens a terminal window with a class of its own, which the
-- window rules know, and perhaps a program in it. Every terminal names these options differently.
--   terminal("foot", "kitty-float", "htop")  ->  foot --app-id kitty-float htop

local known = {
  kitty      = { class = " --class %s",              run = " " },
  foot       = { class = " --app-id %s",             run = " " },
  footclient = { class = " --app-id %s",             run = " " },
  alacritty  = { class = " --class %s",              run = " -e " },
  ghostty    = { class = " --class=io.veonar.%s",    run = " -e " },   -- wants a name with dots
  wezterm    = { class = " start --class %s",        run = " " },
}
local other = { class = "", run = " -e " }    -- most understand this one

return function(terminal, class, command)
  local program = (terminal:match("^%s*(%S+)") or ""):match("[^/]*$")
  local how = known[program] or other
  return terminal .. how.class:format(class) .. (command and how.run .. command or "")
end
