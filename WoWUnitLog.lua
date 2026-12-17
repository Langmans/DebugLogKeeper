-- WoWUnit's results in _DebugLog, so they are kept with the rest of the log: a line in the
-- "WoWUnit" tab each time a test's status changes. WoWUnit runs each group five times after its
-- event and calls UpdateStatus after every round; that call is hooked, WoWUnit itself is not changed.

local _, ns = ... ---@type string, Addon
local Addon = ns

local TAB = "WoWUnit"
local STATUS = { "Idle", "Passed", "Mixed", "Failed" } -- by WoWUnit's Test:Status()
local PASSED = 2
local logged = {} ---@type table<AddonUnitTest, number> the status last logged per test

---A name or error as one _DebugLog column: plain text on one line, a ~ (which splits columns)
---and a | (which starts a code) escaped.
---@param text string
---@return string
local function Column(text)
    text = Addon.Plain(text):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):gsub("|", "||"):gsub("~", "≈")
    return text
end

---Logs every test whose status changed since the last round; idle tests are skipped.
function Addon.LogTests()
    local api, unit = DLAPI, WoWUnit
    if not api or not unit then return end
    for _, group in ipairs(unit.children) do
        for _, test in ipairs(group.children) do
            local status = test:Status()
            if status > 1 and logged[test] ~= status then
                logged[test] = status
                -- _DebugLog shows the last "word~" in front as the category: the group, so the
                -- dropdown filters by addon; the test's name leads the message.
                local line = Column(group.name) .. "~" .. Column(test.name) .. ": " .. STATUS[status]
                if status > PASSED then line = "WARN~" .. line .. ": " .. Column(test.errors[1]) end
                api.DebugLog(TAB, "%s", line)
            end
        end
    end
end

if WoWUnit then hooksecurefunc(WoWUnit, "UpdateStatus", Addon.LogTests) end
