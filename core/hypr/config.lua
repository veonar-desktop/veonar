-- config.lua — Veonar's defaults, the same for everyone.
-- Your own settings go into ~/.config/veonar/hypr.lua (see personal-example.lua). They win over
-- what was chosen in the settings window (settings.lua), which wins over the values here.
-- Pure data: apps, monitors, input, appearance, binds, rules, autostart.
-- Logic lives in lib.lua (the DSL) and actions.lua (functions for binds).
--
-- Mental model:
--   want a new keybind?      add a row to the binds tables below
--   want a new window rule?  add a row to window_rules
--   new default app?         edit the table at the top
-- You should almost never need to touch lib.lua or actions.lua.

local m       = require("lib")
local actions = require("actions")
local chosen  = require("settings")
local in_terminal = require("terminal")

-- Personal settings, if there are any. Hyprland's require() also reloads when the file
-- changes; if it has an error, Hyprland shows that and returns an empty table.
local personal = {}
local personal_path = os.getenv("HOME") .. "/.config/veonar/hypr.lua"
local f = io.open(personal_path)
if f then
  f:close()
  personal = require(personal_path)
  if type(personal) ~= "table" then personal = {} end   -- no `return { ... }` in it
end

--==============================================================================
-- 1. Environment
--==============================================================================
-- Hints for Electron and Qt apps.
-- Nvidia variables live in core/uwsm/env, which sets them only when the driver is loaded.
local env = {
  { "ELECTRON_OZONE_PLATFORM_HINT", "auto"   },
  { "QS_ICON_THEME",                "Papirus-Dark" },  -- quickshell tray icons, matches GTK icon-theme
  { "QT_QPA_PLATFORMTHEME",         "qt5ct" },  -- Qt colors from theme/qt; qt6ct answers to this name too
}
for _, e in ipairs(env) do hl.env(e[1], e[2]) end

--==============================================================================
-- 2. Applications
--==============================================================================
-- Single source of truth. Referenced by binds + autostart below.

local app = {
  terminal    = "kitty",
  fileManager = "nemo",
  browser     = "veonar-firefox open",  -- the default profile, see docs/firefox.md
}
local by_hand = {}   -- what hypr.lua decides, for the settings window
for name, cmd in pairs(app) do app[name] = chosen.text("apps", name, cmd) end
for name, cmd in pairs(personal.apps or {}) do
  app[name] = cmd
  by_hand["apps." .. name] = true
end

-- Chromium and its relatives have another word for it than Firefox
local private_window = " --private-window"
for _, name in ipairs({ "chromium", "chrome", "brave", "vivaldi" }) do
  if app.browser:find(name, 1, true) then private_window = " --incognito" end
end

-- Upgrades don't bring new default apps: who installed Veonar before Lull may still have Apostrophe
local markdown = "lull --last"
local lull, apostrophe = io.open("/usr/bin/lull"), io.open("/usr/bin/apostrophe")
if apostrophe and not lull then markdown = "apostrophe" end
if lull then lull:close() end
if apostrophe then apostrophe:close() end

-- Apps waiting on the magic workspaces, ALT + 1..4. Started with the desktop.
local magic = {
  app.browser,
  "uwsm app -- " .. markdown,
  "uwsm app -- gnome-text-editor",
  "uwsm app -- " .. app.fileManager,
}
-- What the cheatsheet calls them.
local magic_names = { "browser", "Markdown editor", "text editor", "files" }
local own_magic = {}   -- false leaves one empty
for i = 1, 4 do
  own_magic[i] = chosen.text("magic", tostring(i), nil)
  if chosen.switch("magic", tostring(i), true) == false then own_magic[i] = false end
end
for i, cmd in pairs(personal.magic or {}) do
  own_magic[i] = cmd
  by_hand["magic." .. i] = true
end
for i, cmd in pairs(own_magic) do
  magic[i] = cmd
  magic_names[i] = cmd and cmd:gsub("^uwsm app %-%- ", ""):match("^%S+") or "empty"
  magic_names[i] = magic_names[i]:match("[^/]+$") or magic_names[i]
end

--==============================================================================
-- 3. Monitors
--==============================================================================
-- Fixed layouts are personal. The empty-name catch-all sets up every other monitor.
m.monitors(personal.monitors or {})
m.monitors {
  { output = "",     mode = "preferred",     position = "auto", scale = 1 },
}

--==============================================================================
-- 4. Input
--==============================================================================
-- The layout is a system setting, shared with the login screen: see keyboard.lua.
local keyboard = require("keyboard")
local input = {
  repeatDelay   = chosen.number("input", "repeatDelay", 200, 100, 1000),
  repeatRate    = chosen.number("input", "repeatRate", 70, 1, 200),
  mouseSpeed    = chosen.number("input", "mouseSpeed", 0, -1, 1),
  naturalScroll = chosen.switch("input", "naturalScroll", true),
}
hl.config {
  input = {
    kb_layout    = keyboard.kb_layout,
    kb_variant   = keyboard.kb_variant,
    kb_options   = keyboard.kb_options,
    repeat_delay = input.repeatDelay,
    repeat_rate  = input.repeatRate,
    follow_mouse = 1,
    sensitivity  = input.mouseSpeed,
    touchpad     = { natural_scroll = input.naturalScroll },
  },
  cursor = {
    no_hardware_cursors = true,
  },
}

--==============================================================================
-- 5. Appearance
--==============================================================================
-- The accent color of the settings window also colors the active window's border
local accent = chosen.text("colors", "green", ""):match("^#(%x%x%x%x%x%x)$")
hl.config {
  general = {
    gaps_in                = 5,
    gaps_out               = {top=4, right=12, bottom=12, left=12},
    border_size            = 2,
    col = {
      active_border   = "rgba(" .. (accent or "98971a") .. "ff)",
      inactive_border = "rgba(595959aa)",
    },
    resize_on_border       = false,
    allow_tearing          = false,
    layout                 = "dwindle",
  },
  decoration = {
    rounding        = 10,
    rounding_power  = 2,
    active_opacity  = 1.0,
    inactive_opacity= 1.0,
    shadow = { enabled = true, range = 4, render_power = 3, color = "rgba(1a1a1aee)" },
    blur   = { enabled = true, size = 3, passes = 1, vibrancy = 0.1696 },
  },
  dwindle = {
    preserve_split = true,
  },
  master = {
    new_status = "master",
  },
  misc = {
    force_default_wallpaper = 0,
    disable_hyprland_logo   = true,
    vrr                     = false,
  },
  -- A fullscreen video must not change the monitor's mode or picture profile:
  -- an external monitor goes dark while it switches.
  render = {
    cm_auto_hdr       = 0,
    send_content_type = false,
  },
}

-- Animations: the curves and timings of Hyprland's example config (licenses/hyprland.LICENSE).
--   hl.curve(name, { type = "bezier", points = { {x1,y1}, {x2,y2} } })
--   hl.animation({ leaf = name, enabled = true, speed = N, bezier = "curve", style = "..."? })
-- bezier control points map: NAME,a,b,c,d  ->  points = { {a,b}, {c,d} }
hl.config { animations = { enabled = true } }

local curves = {
  { "easeOutQuint",   {0.23, 1},    {0.32, 1}   },
  { "easeInOutCubic", {0.65, 0.05}, {0.36, 1}   },
  { "linear",         {0, 0},       {1, 1}      },
  { "almostLinear",   {0.5, 0.5},   {0.75, 1.0} },
  { "quick",          {0.15, 0},    {0.1, 1}    },
}
for _, c in ipairs(curves) do
  hl.curve(c[1], { type = "bezier", points = { c[2], c[3] } })
end

-- { leaf, speed, bezier, style? }
local anims = {
  { "global",        10,   "default" },
  { "border",        5.39, "easeOutQuint" },
  { "windows",       4.79, "easeOutQuint" },
  { "windowsIn",     4.1,  "easeOutQuint", "popin 87%" },
  { "windowsOut",    1.49, "linear",       "popin 87%" },
  { "fadeIn",        1.73, "almostLinear" },
  { "fadeOut",       1.46, "almostLinear" },
  { "fade",          3.03, "quick" },
  { "layers",        3.81, "easeOutQuint" },
  { "layersIn",      4,    "easeOutQuint", "fade" },
  { "layersOut",     1.5,  "linear",       "fade" },
  { "fadeLayersIn",  1.79, "almostLinear" },
  { "fadeLayersOut", 1.39, "almostLinear" },
  { "workspaces",    1.94, "almostLinear", "fade" },
  { "workspacesIn",  1.21, "almostLinear", "fade" },
  { "workspacesOut", 1.94, "almostLinear", "fade" },
}
for _, a in ipairs(anims) do
  hl.animation({ leaf = a[1], enabled = true, speed = a[2], bezier = a[3], style = a[4] })
end

--==============================================================================
-- 6. Workspace rules
--==============================================================================
-- Workspaces 1..9 always exist, on the main monitor.
--
-- Main monitor = the first connected output in this list: external monitor on a
-- desktop, built-in panel (eDP) on a laptop. Read from /sys because Hyprland may not
-- know its monitors yet while the config loads. Nothing found -> no monitor in the rule.
local function main_monitor()
  for _, name in ipairs({ "DP-1", "HDMI-A-1", "eDP-1", "eDP-2", "Virtual-1" }) do
    for card = 0, 3 do
      local f = io.open("/sys/class/drm/card" .. card .. "-" .. name .. "/status")
      if f then
        local status = f:read("l")
        f:close()
        if status == "connected" then return name end
      end
    end
  end
end

local ws_monitor = main_monitor()
local ws_rules = {}
for i = 1, 9 do
  ws_rules[#ws_rules + 1] = { workspace = tostring(i), monitor = ws_monitor, persistent = true }
end
m.workspace_rules(ws_rules)

--==============================================================================
-- 7. Window rules
--==============================================================================
m.window_rules {
  -- floats
  { match = { class = "virt-manager" },        float = true },
  { match = { class = "^(io\\.veonar\\.)?(kitty-float)$" },      float = true },
  { match = { class = "^(qalculate-gtk)$" },    float = true },
  { match = { class = "^(screenkey)$" },        float = true },
  { match = { class = "^(org\\.quickshell)$", title = "^(Firefox profiles|Settings)$" }, float = true },

  -- suppress maximize from everything
  { match = { class = ".*" },                   suppress_event = "maximize" },

  -- Fixes dragging in XWayland apps (from Hyprland's example config).
  { name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true,
              fullscreen = false, pin = false },
    no_focus = true },

  -- app -> special/real workspace placement.
  -- `silent` is NOT a rule field — it rides inside the workspace value string.
  { match = { class = "^(io\\.veonar\\.)?(kitty-magicterm)$" },  workspace = "special:magicterm silent" },
  { match = { class = "^(org.gnome.gitlab.somas.Apostrophe)$" }, workspace = "special:magic2 silent" },
  { match = { class = "^(org.gnome.TextEditor)$" }, workspace = "special:magic3 silent" },
  { match = { class = "^(io\\.veonar\\.)?(kitty-system-upgrade)$" }, workspace = "1" },

  { match = { class = "FreeCAD" },               no_focus = true },

  { match = { class = "^(one\\.alynx\\.showmethekey)$" },
    float = true, pin = true, no_focus = false, opacity = 0.5 },
}

--==============================================================================
-- 8. Keybinds
--==============================================================================
-- Modifiers, for reference (inlined into the strings below):
--   SUPER            -> mainMod
--   CTRL + ALT   -> secondaryMod
--   ALT            -> optMod

-- `desc` and `group` are shown in the cheatsheet (SUPER + /): give every new bind both.

-- 8a. Launchers, tools, screenshots ------------------------------------------
m.binds {
  group = "Apps",
  { "SUPER + slash",          "exec", "qs ipc call cheatsheet toggle",       desc = "Show this cheatsheet" },
  { "SUPER + D",              "exec", "qs ipc call launcher toggle",         desc = "Launcher: apps, clipboard, emoji" },
  { "SUPER + RETURN",         "exec", app.terminal,                          desc = "Terminal" },
  { "SUPER + SHIFT + RETURN", "exec", in_terminal(app.terminal, "kitty-float"), desc = "Floating terminal" },
  { "SUPER + E",              "exec", app.fileManager,                       desc = "Files" },
  { "SUPER + W",              "exec", app.browser,                           desc = "Browser" },
  { "SUPER + SHIFT + W",      "exec", app.browser .. private_window,         desc = "Private browser window" },
  { "SUPER + A",              "exec", "io.github.alainm23.planify.quick-add",  desc = "Add a task (Planify)" },
  { "SUPER + period",         "exec", "qs ipc call launcher emoji",          desc = "Emoji" },
  { "SUPER + N",              "exec", "qs ipc call quicksettings toggle",    desc = "Quick settings: Wi-Fi, VPN, Bluetooth, power" },
}

m.binds {
  group = "Screenshots",
  { "SUPER + P",              "exec", "hyprshot --freeze --silent --clipboard-only -m region",
    desc = "Copy an area" },
  { "SUPER + SHIFT + P",      "exec",
    "hyprshot --freeze -m region -o ~/Pictures/screenshots -f $(date '+%Y-%m-%d_%H-%M-%S').png",
    desc = "Save an area to Pictures/screenshots" },
  { "SUPER + CTRL + P",     "exec",
    "tmpfile=$(mktemp --suffix=.png) && hyprshot --freeze --silent --raw -m region > \"$tmpfile\" && " ..
    "tesseract \"$tmpfile\" stdout -l eng | wl-copy && rm \"$tmpfile\" && " ..
    "notify-send \"text copied $(wl-paste)\"",
    desc = "Copy the text in an area" },
}

-- 8b. Window management ------------------------------------------------------
m.binds {
  group = "Windows",
  { "SUPER + Q",         "close",      desc = "Close" },
  { "SUPER + F",         "fullscreen", desc = "Fullscreen" },
  { "SUPER + T",         "float",      desc = "Float / tile" },
  { "SUPER + SHIFT + D", "pseudo",     desc = "Keep its own size in the tile" },

  -- vim-style focus movement
  { "SUPER + h", "movefocus", "l", desc = "Focus left / down / up / right" },
  { "SUPER + j", "movefocus", "d", desc = "Focus left / down / up / right" },
  { "SUPER + k", "movefocus", "u", desc = "Focus left / down / up / right" },
  { "SUPER + l", "movefocus", "r", desc = "Focus left / down / up / right" },

  -- with the mouse; these need opts = { mouse = true }
  { "SUPER + mouse:272", "drag",   desc = "Move",   opts = { mouse = true } },
  { "SUPER + mouse:273", "resize", desc = "Resize", opts = { mouse = true } },
}

-- 8c. Workspaces — switch 1..9 and move-to 1..9 (generated) ------------------
-- 0 -> workspace 10 (kept explicit; it's the odd one out)
local go, send = "Go to workspace 1–10", "Move the window to workspace 1–10"
m.range(1, 9, function(i) return { "SUPER + " .. i, "ws", i, group = "Workspaces", desc = go } end)
m.bind { "SUPER + 0", "ws", 10, group = "Workspaces", desc = go }
m.range(1, 9, function(i) return { "SUPER + SHIFT + " .. i, "win_to", i, group = "Workspaces", desc = send } end)
m.bind { "SUPER + SHIFT + 0", "win_to", 10, group = "Workspaces", desc = send }

-- scroll + relative workspace movement
m.binds {
  group = "Workspaces",
  { "SUPER + mouse_down", "ws_rel", "e+1", desc = "Next / previous" },
  { "SUPER + mouse_up",   "ws_rel", "e-1", desc = "Next / previous" },

  -- secondaryMod (CTRL + ALT) arrows/jk
  { "CTRL + ALT + left",          "ws_rel",     "e-1", desc = "Previous / next" },
  { "CTRL + ALT + right",         "ws_rel",     "e+1", desc = "Previous / next" },
  { "CTRL + ALT + SHIFT + left",  "win_to_rel", "e-1", desc = "Move the window to the previous one" },
  { "CTRL + ALT + SHIFT + j",     "win_to_rel", "e-1", desc = "Move the window to the previous one" },
  { "CTRL + ALT + SHIFT + right", "win_to_rel", "e+1", desc = "Move the window to the next one" },
  { "CTRL + ALT + SHIFT + k",     "win_to_rel", "e+1", desc = "Move the window to the next one" },

  { "CTRL + ALT + S", "fn", actions.move_workspace_to_other_monitor, desc = "Move the workspace to the other monitor" },
}

-- 8d. Special / magic workspaces (generated) ---------------------------------
-- toggle magic1..4 with ALT + [1-4], move-to with ALT + SHIFT + [1-4]
m.range(1, 4, function(i)
  return { "ALT + " .. i, "special", "magic" .. i, group = "Magic workspaces", desc = "Show / hide: " .. magic_names[i] }
end)
m.binds {
  group = "Magic workspaces",
  { "ALT + S", "special", "magicterm",          desc = "Show / hide: terminal" },
  { "ALT + Q", "fn", actions.toggle_special_off, desc = "Hide the open one" },
}
m.range(1, 4, function(i)
  return { "ALT + SHIFT + " .. i, "win_to_special", "magic" .. i, group = "Magic workspaces", desc = "Move the window there" }
end)
m.bind { "ALT + SHIFT + S", "win_to_special", "magicterm", group = "Magic workspaces", desc = "Move the window there" }

-- 8e. Session / utilities ----------------------------------------------------
m.binds {
  group = "System",
  { "SUPER + comma",  "exec", "qs ipc call settings toggle", desc = "Settings" },
  { "CTRL + ALT + L", "exec", "qs ipc call lock activate", desc = "Lock" },
  { "CTRL + ALT + Q", "exec", "qs ipc call logout toggle", desc = "Log out, restart, shut down" },
  { "CTRL + ALT + U", "exec",
    in_terminal(app.terminal, "kitty-system-upgrade", "veonar-upgrade"), desc = "Upgrade the system" },
  { "CTRL + ALT + R", "exec", "pkill qs ; hyprctl dispatch 'hl.exec_cmd(\"qs\")'", desc = "Restart the bar and shell" },
}

-- 8f. Media / hardware keys --------------------------------------------------
-- bindel = repeating + locked ; bindl = locked (fire while screen locked)
local rep_lock  = { repeating = true, locked = true }
local lock_only = { locked = true }
m.binds {
  group = "Media keys",
  { "XF86AudioRaiseVolume",  "exec", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", desc = "Volume",     opts = rep_lock },
  { "XF86AudioLowerVolume",  "exec", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-",      desc = "Volume",     opts = rep_lock },
  { "XF86AudioMute",         "exec", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",     desc = "Mute",       opts = rep_lock },
  { "XF86AudioMicMute",      "exec", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle",   desc = "Mute the microphone", opts = rep_lock },
  { "XF86MonBrightnessUp",   "exec", "brightnessctl -e4 -n2 set 5%+",                  desc = "Brightness", opts = rep_lock },
  { "XF86MonBrightnessDown", "exec", "brightnessctl -e4 -n2 set 5%-",                  desc = "Brightness", opts = rep_lock },

  { "XF86AudioPrev",  "exec", "playerctl previous",   desc = "Previous / next track", opts = lock_only },
  { "XF86AudioNext",  "exec", "playerctl next",       desc = "Previous / next track", opts = lock_only },
  { "XF86AudioPlay",  "exec", "playerctl play-pause", desc = "Play / pause", opts = lock_only },
  { "XF86AudioPause", "exec", "playerctl play-pause", desc = "Play / pause", opts = lock_only },
}

--==============================================================================
-- 9. Autostart
--==============================================================================
-- Runs once, when Hyprland starts. A plain hl.exec_cmd outside of this would start
-- everything again at each reload. Its second argument holds window rules, here the workspace.
hl.on("hyprland.start", function()
  hl.exec_cmd("uwsm app -- dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
  hl.exec_cmd("uwsm app -- /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")

  hl.exec_cmd("uwsm app -- " .. in_terminal(app.terminal, "kitty-magicterm", "tmux"))
  for i = 1, 4 do
    local bin = magic[i] and magic[i]:match("^uwsm app %-%- ([%w%-_.]+)")
    local found = bin and io.open("/usr/bin/" .. bin)
    if found then found:close() end
    -- skip what isn't installed: the default apps can be removed
    if magic[i] and (found or not bin) then
      hl.exec_cmd(magic[i], { workspace = "special:magic" .. i .. " silent" })
    end
  end

  -- clipboard history backing store for LauncherOverlay.qml's clipboard tabs
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")

  hl.exec_cmd("/usr/bin/qs")

  hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
end)

--==============================================================================
-- 10. Lid switch
--==============================================================================
-- Closing the lid turns the built-in screen off.
hl.bind("switch:on:Lid Switch",  hl.dsp.exec_cmd('hyprctl keyword monitor "eDP-1, disable"'),                    { locked = true })
hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd('hyprctl keyword monitor "eDP-1, preferred, auto-right, 1"'),   { locked = true })

--==============================================================================
-- 11. Personal settings  (last, so they win over the defaults above)
--==============================================================================
if personal.autostart then
  hl.on("hyprland.start", function() personal.autostart(app) end)
end
if personal.setup then personal.setup(m, app) end

-- For the shell: what is in use now
local magic_now = {}
for i = 1, 4 do magic_now[i] = magic[i] or false end
chosen.report {
  apps = app, magic = magic_now, input = input, byHand = by_hand,
  terminal = {
    float   = in_terminal(app.terminal, "kitty-float", ""),
    upgrade = in_terminal(app.terminal, "kitty-system-upgrade", "veonar-upgrade"),
  },
}

-- expose app table for any other module that wants it
return { apps = app }
