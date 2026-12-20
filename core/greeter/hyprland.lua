-- Bare Hyprland for the login screen: no binds, no apps, only the greeter.
-- The keyboard layout comes from keyboard.lua, the same file the desktop uses: otherwise the
-- password could come out different. Own settings for this screen: /etc/veonar/greeter.lua.
--
-- Errors must never keep anyone from logging in, so both files are optional here.
package.path = os.getenv("VEONAR_GREETER_DIR") .. "/?.lua;" .. package.path
local found, keyboard = pcall(require, "keyboard")
if not found or type(keyboard) ~= "table" then keyboard = {} end

hl.monitor { output = "", mode = "preferred", position = "auto", scale = 1 }

hl.config {
  input = {
    kb_layout    = keyboard.kb_layout or "us",
    kb_variant   = keyboard.kb_variant or "",
    kb_options   = keyboard.kb_options or "caps:swapescape",
    repeat_delay = 200,
    repeat_rate  = 70,
    touchpad     = { natural_scroll = true },
  },
  cursor = { no_hardware_cursors = true },
  animations = { enabled = false },
  misc = {
    force_default_wallpaper  = 0,
    disable_hyprland_logo    = true,
    disable_splash_rendering = true,
    disable_watchdog_warning = true,
    background_color         = "rgb(1d2021)",
  },
  ecosystem = { no_update_news = true, no_donation_nag = true },
}

local own = "/etc/veonar/greeter.lua"
local f = io.open(own)
if f then
  f:close()
  pcall(require, own)
end

hl.on("hyprland.start", function()
  hl.exec_cmd(os.getenv("VEONAR_GREETER_CMD") .. " --ui")
end)
