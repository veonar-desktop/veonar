-- settings.lua — what was chosen in the settings window: ~/.config/veonar/settings.json.
-- Only the window writes that file. It wins over the defaults in config.lua, and your own
-- hypr.lua wins over both.
--
-- report() goes the other way: it tells the shell what is in use, and what hypr.lua decides.

local M = {}

-- JSON, as JavaScript writes it. An error says where.
local function decode(s)
  local i = 1
  local function fail(what) error(what .. " at character " .. i, 0) end
  local function space() i = s:find("%S", i) or #s + 1 end
  local function at() return s:sub(i, i) end

  local escapes = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
  local function text()
    local parts = {}
    i = i + 1
    while true do
      local j = s:find('["\\]', i)
      if not j then fail("a text without an end") end
      parts[#parts + 1] = s:sub(i, j - 1)
      if s:sub(j, j) == '"' then
        i = j + 1
        return table.concat(parts)
      end
      local c = s:sub(j + 1, j + 1)
      if c == "u" then
        local code = tonumber(s:sub(j + 2, j + 5), 16)
        if not code then fail("a wrong \\u") end
        parts[#parts + 1] = utf8.char(code)
        i = j + 6
      else
        if not escapes[c] then fail("a wrong \\") end
        parts[#parts + 1] = escapes[c]
        i = j + 2
      end
    end
  end

  local value
  local function block(object, close)
    local result = {}
    i = i + 1
    space()
    if at() == close then i = i + 1; return result end
    while true do
      if object then
        space()
        if at() ~= '"' then fail("a name is missing") end
        local key = text()
        space()
        if at() ~= ":" then fail("a : is missing") end
        i = i + 1
        result[key] = value()
      else
        result[#result + 1] = value()
      end
      space()
      local c = at()
      i = i + 1
      if c == close then return result end
      if c ~= "," then fail("a , is missing") end
    end
  end

  function value()
    space()
    local c = at()
    if c == '"' then return text() end
    if c == "{" then return block(true, "}") end
    if c == "[" then return block(false, "]") end
    if s:sub(i, i + 3) == "true" then i = i + 4; return true end
    if s:sub(i, i + 4) == "false" then i = i + 5; return false end
    if s:sub(i, i + 3) == "null" then i = i + 4; return nil end
    local number = s:match("^-?[%d.]+[eE]?[+-]?%d*", i)
    if not number or not tonumber(number) then fail("something unknown") end
    i = i + #number
    return tonumber(number)
  end
  return value()
end

local function encode(v)
  if type(v) == "table" then
    local parts = {}
    for key, item in pairs(v) do parts[#parts + 1] = encode(tostring(key)) .. ":" .. encode(item) end
    return "{" .. table.concat(parts, ",") .. "}"
  elseif type(v) == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"'
  end
  return tostring(v)
end

-- A broken file must not cost anyone the desktop: then nothing is set
local data = {}
local f = io.open(os.getenv("HOME") .. "/.config/veonar/settings.json")
if f then
  local ok, result = pcall(decode, f:read("a"))
  f:close()
  if ok and type(result) == "table" then data = result end
end

local function group(name) return type(data[name]) == "table" and data[name] or {} end

function M.text(name, key, default)
  local v = group(name)[key]
  return type(v) == "string" and v ~= "" and v or default
end

function M.number(name, key, default, min, max)
  local v = group(name)[key]
  return type(v) == "number" and v >= min and v <= max and v or default
end

function M.switch(name, key, default)
  local v = group(name)[key]
  if type(v) == "boolean" then return v end
  return default
end

-- Read by core/quickshell/Settings.qml
function M.report(state)
  local dir = os.getenv("XDG_RUNTIME_DIR")
  local out = dir and io.open(dir .. "/veonar-desktop.json", "w")
  if not out then return end
  out:write(encode(state), "\n")
  out:close()
end

return M
