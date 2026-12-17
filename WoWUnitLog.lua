-- WoWUnit's results in _DebugLog, so they are kept with the rest of the log: a line in the
-- "WoWUnit" tab each time a test's status changes. WoWUnit runs each group five times after its
-- event and calls UpdateStatus after every round; that call is hooked, WoWUnit itself is not changed.
-- The tab gets a format of its own, with the result and the addon in columns of their own.

local addonName, ns = ... ---@type string, Addon
local Addon = ns

local TAB = "WoWUnit"
local FORMAT = addonName .. TAB -- the format's handle in _DebugLog
local STATUS = { "Idle", "Passed", "Mixed", "Failed" } -- by WoWUnit's Test:Status()
local PASSED = 2
local logged = {} ---@type table<AddonUnitTest, number> the status last logged per test

-- Text colours by result, and for _DebugLog's own flags as it colours them.
local COLOURS = {
    Passed = "ffffff",
    Mixed = "ffff88",
    Failed = "ff8888",
    WARN = "8888ff",
    ERR = "ff8888",
    OK = "88ff88",
}
local WHITE = COLOURS.Passed

---A name or error as one _DebugLog column: plain text on one line, a ~ (which splits columns)
---and a | (which starts a code) escaped.
---@param text string
---@return string
local function Column(text)
    text = Addon.Plain(text):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):gsub("|", "||"):gsub("~", "≈")
    return text
end

---Whether a row passes the filter bar: a dropdown wants its column to be the value, the search
---box wants the text in any column, case ignored.
---@param cells string[] the row's result, addon and message
---@param flex string[] per column: "drop", "search" or other
---@param filter table<number, string>? per column what the bar holds
---@return boolean
local function Passes(cells, flex, filter)
    if not filter then return true end
    for j, kind in ipairs(flex) do
        local want = filter[j]
        if want and want ~= "" then
            if kind == "drop" and cells[j - 2] ~= want then return false end
            if kind == "search" then
                want = want:lower()
                local found = false
                for _, cell in ipairs(cells) do
                    found = found or cell:lower():find(want, 1, true) ~= nil
                end
                if not found then return false end
            end
        end
    end
    return true
end

---The tab's rows for _DebugLog's table, as its formats give them: per row and column the text
---shown and the value it sorts by. Nil while the tab is not on show.
---@param tab string
---@param flex string[]
---@param filter table<number, string>?
---@return table[]? rows
---@return string[]? flex
local function Rows(tab, flex, filter)
    local gui, api = Addon.GUI(), DLAPI
    if not gui or not api or not gui.display or gui.view ~= tab then return end
    local source = Addon.Source()
    local log = source and source.debuglog and source.debuglog[tab] or {}
    local rows = {}
    for k, entry in ipairs(log) do
        local result, addon, text = entry.m:match("^(%a+)~([^~]*)~(.*)$")
        local colour = COLOURS[result]
        if not colour then
            -- One of _DebugLog's own lines, "FLAG~text".
            local flag, rest = entry.m:match("^(%u+)~(.*)$")
            result, addon, text, colour = "", "", rest or entry.m, COLOURS[flag] or WHITE
        end
        if
            Passes({ result, addon, text } --[[@as string[] ]], flex, filter)
        then
            rows[#rows + 1] = {
                data = {
                    { k, k },
                    { api.TimeToString(entry.t), entry.t },
                    { result, result },
                    { addon, addon },
                    { "|cff" .. colour .. text .. "|r", text },
                },
            }
        end
    end
    return rows, flex
end

-- The tab's columns: the result is short and gets a dropdown; an addon dropdown would be too
-- narrow to read, so the search box finds an addon.
local DEFINITION = {
    colNames = { "ID", "Time", "Result", "Addon", "Message" },
    colWidth = { 0.05, 0.12, 0.06, 0.2, 0.57 },
    colFlex = { "flex", "flex", "drop", "flex", "search" },
    statusText = { "Sort by ID", "Sort by Time", "Sort by Result", "Sort by Addon", "Sort by Message" },
    GetSTData = Rows,
}

---Logs every test whose status changed since the last round; idle tests are skipped. The first
---time, before the tab exists, it gets its format.
function Addon.LogTests()
    local api, unit = DLAPI, WoWUnit
    if not api or not unit then return end
    if not api.IsFormatRegistered(FORMAT) then
        api.RegisterFormat(FORMAT, DEFINITION)
        api.SetFormat(TAB, FORMAT)
    end
    for _, group in ipairs(unit.children) do
        for _, test in ipairs(group.children) do
            local status = test:Status()
            if status > 1 and logged[test] ~= status then
                logged[test] = status
                local line = STATUS[status] .. "~" .. Column(group.name) .. "~" .. Column(test.name)
                if status > PASSED then line = line .. ": " .. Column(test.errors[1]) end
                api.DebugLog(TAB, "%s", line)
            end
        end
    end
end

if WoWUnit then hooksecurefunc(WoWUnit, "UpdateStatus", Addon.LogTests) end
