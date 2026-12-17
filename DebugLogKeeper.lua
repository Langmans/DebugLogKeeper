-- Keeps _DebugLog's log past a reload: that addon holds its lines in memory only, so at logout
-- (which a /reload is too) this session's lines go into the saved variables as plain text, newest
-- session first. The README says where the file is and what it looks like.

local addonName, ns = ... ---@type string, Addon
local Addon = ns

Addon.NAME = addonName
Addon.SLASH_ALIAS = "dlsave"
Addon.MAX_LINES = 2000 -- per tab and session, the newest
Addon.MAX_SESSIONS = 5

local DEBUGLOG = "_DebugLog" -- the addon whose log this keeps
local STAMP = "%Y-%m-%d %H:%M:%S"
local started = time()

---A global of the addon's own, the folder name first ("DebugLogKeeperDB").
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

---A log line without the client's escape sequences: colours, textures, atlases and link codes
---go, a link keeps its text, an escaped bar becomes one bar and a line break a space.
---@param text string
---@return string
function Addon.Plain(text)
    text = text:gsub("||", "\1")
        :gsub("|c%x%x%x%x%x%x%x%x", "")
        :gsub("|cn[^:]*:", "")
        :gsub("|r", "")
        :gsub("|H.-|h(.-)|h", "%1")
        :gsub("|T.-|t", "")
        :gsub("|A.-|a", "")
        :gsub("|n", " ")
        :gsub("\1", "|")
    return text
end

---The character as the client names it. Forever gives characters a surname, UnitName's second
---value, joined with CHARACTERNAME_SURNAME_SEPARATOR ("Trudy Ps"), and has no realms: its realm
---name is empty. Elsewhere "Name-Realm".
---@return string
local function Character()
    local name, surname = UnitName("player")
    if surname and surname ~= "" then
        local consts = Constants and Constants.CharacterNameSeparatorConsts
        name = name .. (consts and consts.CHARACTERNAME_SURNAME_SEPARATOR or " ") .. surname
    end
    local realm = GetRealmName()
    return realm == "" and name or name .. "-" .. realm
end

---_DebugLog's AceAddon object, nil when it is not there.
---@return AddonDebugLog?
function Addon.Source()
    local aceAddon = LibStub and LibStub("AceAddon-3.0", true)
    ---@type AddonDebugLog?
    local source = aceAddon and aceAddon:GetAddon(DEBUGLOG, true)
    return source
end

---_DebugLog's GUI module, nil when it is not there.
---@return AddonDebugLogGUI?
function Addon.GUI()
    local source = Addon.Source()
    ---@type AddonDebugLogGUI?
    local gui = source and source:GetModule("GUI", true)
    return gui
end

---A reload writes the saved variables, so this is how to get the log onto disk mid-session.
function Addon.Save()
    ReloadUI()
end

---_DebugLog's log: tab name -> its lines. Nil when that addon is missing or logged nothing.
---@return table<string, AddonDebugLogEntry[]>?
local function SourceLog()
    local source = Addon.Source()
    return source and source.debuglog
end

---This session's lines per tab, as plain text with their time, the newest MAX_LINES of each.
---@param log table<string, AddonDebugLogEntry[]>
---@return table<string, string[]>? tabs nil when no tab has a line
local function Tabs(log)
    local tabs
    for tab, entries in pairs(log) do
        if #entries > 0 then
            local first = math.max(1, #entries - Addon.MAX_LINES + 1)
            local lines = {}
            if first > 1 then lines[1] = ("(%d older lines dropped)"):format(first - 1) end
            for i = first, #entries do
                lines[#lines + 1] = date("%H:%M:%S", entries[i].t) .. " " .. Addon.Plain(entries[i].m)
            end
            tabs = tabs or {}
            tabs[tab] = lines
        end
    end
    return tabs
end

---Puts this session in the saved variables, first, and drops the oldest past MAX_SESSIONS.
function Addon.Keep()
    local log = SourceLog()
    local tabs = log and Tabs(log)
    if not tabs then return end
    local key = Addon.Global("DB")
    local db = _G[key] or {} ---@type AddonDB
    _G[key] = db
    db.sessions = db.sessions or {}
    table.insert(db.sessions, 1, {
        from = date(STAMP, started),
        to = date(STAMP, time()),
        character = Character(),
        tabs = tabs,
    })
    for i = #db.sessions, Addon.MAX_SESSIONS + 1, -1 do
        db.sessions[i] = nil
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", Addon.Keep)

local slash = addonName:upper()
_G["SLASH_" .. slash .. "1"] = "/" .. addonName:lower()
_G["SLASH_" .. slash .. "2"] = "/" .. Addon.SLASH_ALIAS
SlashCmdList[slash] = Addon.Save
