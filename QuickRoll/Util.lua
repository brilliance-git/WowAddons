-- Shared helpers for the addons in this repo: hidden values and player names.
--
-- The master copy is shared/Util.lua. Each addon that uses it carries an
-- identical Util.lua, so it still works installed on its own. Edit the master
-- only: scripts/deploy.ps1 copies it into every addon that has a Util.lua.
--
-- Hidden ("secret") values: Forever hides some values from addons, mostly in
-- combat and boss fights. Testing, comparing or indexing one is an error;
-- issecretvalue is the only safe thing to ask about it.
--   Util.IsSecret(v)        true if the game is hiding v
--   Util.Plain(v)           v, or nil when it's hidden
--   Util.PlainCopy(t)       a table without its hidden fields (deep copy)
--
-- Player names: Forever has no realms. Every character has a last name, and
-- UnitName returns it as a second value, where the realm used to be; UnitName
-- on its own is only the first name, which several players can share. These
-- all use "First Last", the way the game writes it in chat and Group Finder.
--   Util.FullName(name)     any spelling ("first-last", "First Last-Realm") ->
--                           "First Last"; nil if empty or hidden
--   Util.NameKey(name)      the same in lower case, for comparing
--   Util.SameName(a, b)     true if both are the same full name
--   Util.UnitFullName(unit) "First Last" of a unit, or nil
--   Util.IsMe(name)         true for your own full name
--   Util.MailName(name)     "First-Last", which is what the mailbox wants
--   Util.FindInGroup(name)  unit, full name of a group member (or you). A first
--                           name alone works if only one member has it; if
--                           several do: nil, nil, true

local _, ns = ...
local Util = {}
ns.Util = Util

---------------------------------------------------------------------------
-- Hidden values
---------------------------------------------------------------------------
function Util.IsSecret(v)
  return issecretvalue ~= nil and issecretvalue(v) == true
end
local IsSecret = Util.IsSecret

function Util.Plain(v)
  if IsSecret(v) then return nil end
  return v
end

function Util.PlainCopy(v)
  if IsSecret(v) then return nil end
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do
    if not IsSecret(k) then out[k] = Util.PlainCopy(x) end
  end
  return out
end

---------------------------------------------------------------------------
-- Player names
---------------------------------------------------------------------------
local function IsRealm(value)
  local realm = (GetRealmName and GetRealmName() or ""):gsub("[%s%-]", "")
  return realm ~= "" and value:gsub("[%s%-]", ""):lower() == realm:lower()
end

function Util.FullName(name)
  if IsSecret(name) or type(name) ~= "string" then return nil end
  name = name:match("^%s*(.-)%s*$")
  local before, after = name:match("^(.+)%-(.+)$")
  if before and IsRealm(after) then name = before end
  if not name:find(" ", 1, true) then
    local first, last = name:match("^([^%-]+)%-(.+)$")
    if first then name = first .. " " .. last end
  end
  if name == "" then return nil end
  return (name:gsub("(%S+)", function(w) return w:sub(1, 1):upper() .. w:sub(2) end))
end
local FullName = Util.FullName

function Util.NameKey(name)
  name = FullName(name)
  return name and name:lower()
end
local NameKey = Util.NameKey

function Util.SameName(a, b)
  a = NameKey(a)
  return a ~= nil and a == NameKey(b)
end

function Util.UnitFullName(unit)
  local first, last = UnitName(unit)
  if IsSecret(first) or IsSecret(last) then return nil end
  if type(first) ~= "string" or first == "" or first == UNKNOWNOBJECT then return nil end
  if type(last) == "string" and last ~= "" and not IsRealm(last) and not first:find("[ %-]") then
    return FullName(first .. " " .. last)
  end
  return FullName(first)
end
local UnitFullName = Util.UnitFullName

function Util.IsMe(name)
  return Util.SameName(UnitFullName("player"), name)
end

function Util.MailName(name)
  name = FullName(name)
  return name and (name:gsub("^(%S+)%s+(.+)$", "%1-%2"))
end

function Util.FindInGroup(name)
  local key = NameKey(name)
  if not key then return nil end
  local firstOnly = not key:find(" ", 1, true)
  local unit, full, several
  local function check(u)
    local n = UnitFullName(u)
    local k = n and n:lower()
    if not k then return false end
    if k == key then unit, full, several = u, n, nil; return true end
    if firstOnly and k:match("^%S+") == key then
      if unit and full ~= n then several = true end
      unit, full = u, n
    end
    return false
  end
  if not check("player") then
    local kind = IsInRaid() and "raid" or "party"
    for i = 1, GetNumGroupMembers() do
      if check(kind .. i) then break end
    end
  end
  if several then return nil, nil, true end
  return unit, full
end
