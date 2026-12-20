-- keyboard.lua — the system's keyboard layout, for the desktop (config.lua) and the login
-- screen (core/greeter/hyprland.lua), so a password is typed the same way in both.
--
-- Comes from /etc/vconsole.conf, which localectl writes:
--   localectl set-x11-keymap --no-convert LAYOUT "" VARIANT OPTIONS
-- Without a layout there it is "us". Caps Lock and Escape are swapped by default, until the
-- installer has asked (it leaves /etc/veonar/keyboard-chosen) or another caps: option is set.

local system = {}
local f = io.open("/etc/vconsole.conf")
if f then
  for line in f:lines() do
    local key, value = line:match("^%s*(XKB%u+)%s*=%s*(.-)%s*$")
    if key then system[key] = value:gsub("[\"']", "") end
  end
  f:close()
end

local options = system.XKBOPTIONS or ""
local chosen = io.open("/etc/veonar/keyboard-chosen")
if chosen then
  chosen:close()
elseif not options:find("caps:", 1, true) then
  options = (options == "" and "" or options .. ",") .. "caps:swapescape"
end

return {
  kb_layout  = (system.XKBLAYOUT or "") ~= "" and system.XKBLAYOUT or "us",
  kb_variant = system.XKBVARIANT or "",
  kb_options = options,
}
