-- Brings Neovim's plugins to the versions tested with Veonar. Used by: veonar-setup home
--
--   nvim -l tested-plugins.lua list  TESTED    one line per plugin: name, version now, tested one
--   nvim -l tested-plugins.lua apply TESTED    change them
--
-- TESTED is Veonar's lock file. Plugins of your own aren't in it, so they stay. So do those you
-- updated yourself to something newer, or get from another address.
local action, tested_path = arg[1], arg[2]
local lock_path = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
local plugin_dir = vim.fn.stdpath("data") .. "/site/pack/core/opt/"

local function read(path)
  local f = assert(io.open(path))
  local text = f:read("*a")
  f:close()
  return vim.json.decode(text)
end

local function write(lock)
  local new = lock_path .. ".new"
  local f = assert(io.open(new, "w"))
  assert(f:write(vim.json.encode(lock, { indent = "  ", sort_keys = true }), "\n"))
  assert(f:close())
  assert(os.rename(new, lock_path))
end

local function git(name, ...)
  local done = vim.system({ "git", "-C", plugin_dir .. name, ... }, { text = true }):wait()
  return done.code == 0, vim.trim(done.stdout or "")
end

local function installed(name) return vim.uv.fs_stat(plugin_dir .. name .. "/.git") ~= nil end

-- True if version `new` comes after `old`. A version that isn't on disk wasn't there at the
-- last update, so it's newer.
local function is_newer(name, new, old)
  if not installed(name) then return true end
  if not git(name, "cat-file", "-e", new .. "^{commit}") then return true end
  return (git(name, "merge-base", "--is-ancestor", old, new))
end

local tested, lock = read(tested_path).plugins, read(lock_path)
local names = {}
for name, want in pairs(tested) do
  local have = lock.plugins[name]
  if not have then
    if not installed(name) then names[#names + 1] = name end
  elseif have.src == want.src and have.rev ~= want.rev and is_newer(name, want.rev, have.rev) then
    names[#names + 1] = name
  end
end
table.sort(names)

if action == "list" then
  for _, name in ipairs(names) do
    local have = lock.plugins[name]
    io.write(("%s %s %s\n"):format(name, have and have.rev:sub(1, 8) or "new", tested[name].rev:sub(1, 8)))
  end
  os.exit(0)
end
assert(action == "apply", "list or apply")
if #names == 0 then os.exit(0) end

-- What isn't on disk yet, Neovim installs at the next start, in the version from this file.
local on_disk = {}
for _, name in ipairs(names) do
  if installed(name) then on_disk[#on_disk + 1] = name end
  if lock.plugins[name] then lock.plugins[name].rev = tested[name].rev else lock.plugins[name] = tested[name] end
end
write(lock)
local ok, err = true, nil
if #on_disk > 0 then ok, err = pcall(vim.pack.update, on_disk, { force = true, target = "lockfile" }) end

-- E.g. without a connection: the file must say what is really there.
local failed = {}
lock = read(lock_path)
for _, name in ipairs(on_disk) do
  local found, rev = git(name, "rev-parse", "HEAD")
  if not found or rev ~= tested[name].rev then
    failed[#failed + 1] = name
    if found then lock.plugins[name].rev = rev end
  end
end
if #failed > 0 then
  write(lock)
  io.stderr:write("not updated: " .. table.concat(failed, ", ") .. (ok and "" or "\n" .. tostring(err)) .. "\n")
  os.exit(1)
end
os.exit(0)
