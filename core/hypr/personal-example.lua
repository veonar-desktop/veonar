-- Example for your own Hyprland settings. Copy it, then change the copy:
--
--   mkdir -p ~/.config/veonar && cp ~/.config/hypr/personal-example.lua ~/.config/veonar/hypr.lua
--   hyprctl reload        (only the first time; later changes apply when you save)
--
-- Veonar's defaults (config.lua) stay untouched, so updates never clash with your changes.
-- Every part is optional. If the file has an error, Hyprland shows it and the defaults stay.
return {
  -- Programs used by the keybinds: terminal, fileManager, browser
  apps = {
    -- terminal = "foot",
  },

  -- Apps waiting on the magic workspaces (ALT + 1..4). Default: browser, Markdown editor,
  -- text editor, files. `false` leaves one empty.
  magic = {
    -- [2] = "uwsm app -- thunderbird",
    -- [4] = false,
  },

  -- Names and modes: hyprctl monitors all. Monitors not listed here are set up automatically.
  monitors = {
    -- { output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 },
  },

  -- Runs after Veonar's defaults: what you set here wins.
  setup = function(m, app)
    -- hl.config { input = { repeat_rate = 40 } }              -- keyboard layout: see the README
    -- hl.unbind("SUPER + E")                                  -- needed before reusing a key
    -- m.bind { "SUPER + E", "exec", app.terminal .. " yazi", desc = "Files (yazi)" }   -- desc: for the cheatsheet, SUPER + /
  end,

  -- Runs once when the desktop starts, not on every reload.
  autostart = function(app)
    -- hl.exec_cmd("uwsm app -- thunderbird", { workspace = "5 silent" })
  end,
}
