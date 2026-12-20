-- lib.lua — the DSL layer.
-- Everything else in this config is DATA; this file is the LOGIC that turns
-- that data into hl.* calls. You write this once and rarely touch it.
--
-- Design: config.lua describes binds/rules as plain Lua tables. The helpers
-- here translate a small set of action TOKENS into real hl.dsp.* dispatchers,
-- with a "fn" escape hatch for anything that needs real logic (see actions.lua).
--
-- The dispatchers are listed in /usr/share/hypr/stubs/hl.meta.lua.

local M = {}

--------------------------------------------------------------------------------
-- Dispatch token map
--------------------------------------------------------------------------------
-- token -> function(arg) returning an HL.Dispatcher.
-- Keep tokens short and intention-revealing; config.lua reads like a DSL.
-- Add a new token here ONCE, then use it freely in config.lua.

local dispatch = {
  -- exec / raw
  exec      = function(a) return hl.dsp.exec_cmd(a) end,
  raw       = function(a) return hl.dsp.exec_raw(a) end,

  -- window ops
  close     = function()  return hl.dsp.window.close() end,
  float     = function()  return hl.dsp.window.float({ action = "toggle" }) end,
  pseudo    = function()  return hl.dsp.window.pseudo() end,
  fullscreen= function()  return hl.dsp.window.fullscreen() end,

  -- focus movement: focus({ direction = "left"/"right"/"up"/"down" })
  movefocus = function(d) return hl.dsp.focus({ direction = d }) end,

  -- workspace switching is hl.dsp.focus({ workspace = N })
  ws        = function(id) return hl.dsp.focus({ workspace = id }) end,
  ws_rel    = function(d)  return hl.dsp.focus({ workspace = d }) end,   -- d = "e+1"/"e-1"

  -- move ACTIVE WINDOW to workspace: window.move({ workspace = N })
  win_to    = function(id) return hl.dsp.window.move({ workspace = id }) end,
  win_to_rel= function(d)  return hl.dsp.window.move({ workspace = d }) end,

  -- special / scratchpad: toggle_special takes a POSITIONAL string
  special       = function(name) return hl.dsp.workspace.toggle_special(name) end,
  win_to_special= function(name) return hl.dsp.window.move({ workspace = "special:" .. name }) end,

  -- cross-monitor
  swap_monitors = function()     return hl.dsp.workspace.swap_monitors() end,

  -- togglesplit (dwindle) via layout dispatcher
  togglesplit   = function()     return hl.dsp.layout("togglesplit") end,

  -- mouse drag/resize: no-arg dispatchers; bind needs { mouse = true } in opts
  drag          = function()     return hl.dsp.window.drag() end,
  resize        = function()     return hl.dsp.window.resize() end,

  -- escape hatch: pass a raw Lua function straight through (actions.lua)
  fn        = function(f) return f end,
}

M.dispatch = dispatch

--------------------------------------------------------------------------------
-- bind()  — the single entry point for all keybinds
--------------------------------------------------------------------------------
-- Row shape:  { keys, token, arg?, desc = ?, group = ?, opts = ? }
--   keys : "SUPER + SHIFT + RETURN"  (plus-joined, per hl.bind)
--   token: a key from `dispatch` above
--   arg  : passed to the token's builder (command string, ws id, direction, fn…)
--   opts : hl.bind options table { locked=, repeating=, release=, ... }
--
-- Two positional forms are accepted for ergonomics:
--   { "SUPER + Q", "close" }                 -- no arg
--   { "SUPER + RETURN", "exec", "kitty" }    -- with arg
-- opts is always the named field `opts = {...}` to keep rows unambiguous.
--
-- desc and group are what the cheatsheet (SUPER + /) shows. They travel through Hyprland as
-- the bind's description, "group › desc"; Cheatsheet.qml reads them back from `hyprctl binds`.
-- Binds with the same group, desc and modifiers share one line there ("1–9").
-- Without a group a bind is listed under "Your own"; without a desc, exec shows its command.

function M.bind(row, group)
  local keys, token, arg = row[1], row[2], row[3]
  local builder = dispatch[token]
  if not builder then
    error(("lib.bind: unknown action token %q for keys %q"):format(tostring(token), tostring(keys)))
  end

  local opts = {}   -- a copy: rows may share one opts table
  for k, v in pairs(row.opts or {}) do opts[k] = v end
  group = row.group or group
  local desc = row.desc or (token == "exec" and arg) or token
  opts.description = opts.description or (group and group .. " › " .. desc or desc)

  hl.bind(keys, builder(arg), opts)
end

-- bind a whole list at once; `group = "..."` in the list applies to all its rows
function M.binds(list)
  for _, row in ipairs(list) do M.bind(row, list.group) end
end

--------------------------------------------------------------------------------
-- Convenience: generate a numbered range of binds via a builder function
--------------------------------------------------------------------------------
-- Used for the 1..9 workspace blocks so we don't hand-write 18 lines.
-- `fn(i)` must return a bind row.
function M.range(from, to, fn)
  for i = from, to do M.bind(fn(i)) end
end

--------------------------------------------------------------------------------
-- Window rules  — emit hl.window_rule from a compact table
--------------------------------------------------------------------------------
-- Row shape:  { match = {...}, <effect> = <value>, ... }
-- Passed through nearly verbatim; this wrapper exists so config.lua can hold a
-- clean list and we map over it (and so we get one error site if a rule is bad).
function M.window_rules(list)
  for _, spec in ipairs(list) do
    hl.window_rule(spec)
  end
end

--------------------------------------------------------------------------------
-- Workspace rules  — emit hl.workspace_rule from a table
--------------------------------------------------------------------------------
function M.workspace_rules(list)
  for _, spec in ipairs(list) do
    hl.workspace_rule(spec)
  end
end

--------------------------------------------------------------------------------
-- Monitors
--------------------------------------------------------------------------------
function M.monitors(list)
  for _, spec in ipairs(list) do
    hl.monitor(spec)
  end
end

return M
