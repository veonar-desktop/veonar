-- hyprland.lua — entry point. Hyprland loads THIS file (~/.config/hypr/hyprland.lua).
-- It just wires the pieces together in the right order. All real content lives in
-- the modules it pulls in. Keep this file boring.
--
-- Load order matters:
--   1. lib      — defines the DSL helpers (no side effects on its own)
--   2. actions  — functions the keybinds use
--   3. config   — the data; requiring it applies every hl.* call as a side effect
--
-- Hyprland's require() is scoped (see wiki). If a third-party module misbehaves
-- under that scoping, the original is available as __require.

-- Make the module dir importable regardless of CWD.
package.path = os.getenv("HOME") .. "/.config/hypr/?.lua;" .. package.path

require("lib")
require("actions")
require("config")   -- this is what actually configures Hyprland
