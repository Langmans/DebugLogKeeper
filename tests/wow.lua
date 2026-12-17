-- A simulated client: _DebugLog as LibStub's AceAddon-3.0 hands it out (only its debuglog table,
-- tab name -> { { t = time, m = text } }) and its DLAPI, WoWUnit's registry of groups and tests,
-- the event frame, the clock, the player and the slash commands. NewClient() resets the globals,
-- loads the .toc's files and logs in.

---A WoWUnit test as the spec sets it up: its status (1 Idle, 2 Passed, 3 Mixed, 4 Failed) and
---its newest error.
---@class TestUnitTest
---@field name string
---@field status number
---@field error? string

---@class TestUnitGroup
---@field name string
---@field tests TestUnitTest[]

---@class TestClientOptions
---@field name? string the addon's folder name, default "DebugLogKeeper"
---@field debuglog? table<string, { t: number, m: string }[]>|false _DebugLog's log; false: that addon is not there
---@field noLibStub? boolean no LibStub at all
---@field noDLAPI? boolean _DebugLog has not registered its DLAPI
---@field saved? table the saved variables as the last logout left them
---@field wowunit? TestUnitGroup[] WoWUnit's groups; nil: WoWUnit is not there
---@field surname? string the character's surname, UnitName's second value on Forever
---@field realm? string GetRealmName(); default "", as on Forever
---@field gui? table _DebugLog's GUI module as another addon may have left it
---@field noGUI? boolean _DebugLog has no GUI module

---@class TestClient
---@field ns table the addon's namespace
---@field name string
---@field now number the clock time() returns; move it forward to let time pass
---@field reloads number how often ReloadUI ran
---@field logged string[] what went to DLAPI.DebugLog, as "tab: text"
---@field gui table _DebugLog's GUI module; a spec sets display and view to show a tab
---@field formats table<string, table> the formats registered through DLAPI, by handle
---@field tabFormats table<string, string> the format set per tab through DLAPI
---@field Logout fun(self: TestClient) fires PLAYER_LOGOUT
---@field Saved fun(self: TestClient): table? the addon's saved variables
---@field Slash fun(self: TestClient, command: string) runs a slash command as typed
---@field RunTests fun(self: TestClient) one round of WoWUnit's tests: its UpdateStatus runs

---WoWUnit's registry (WoWUnit.children) for the groups: each test answers Status() from the
---spec's table, so a spec can change a status between rounds.
---@param groups TestUnitGroup[]
---@return table
local function UnitRegistry(groups)
    local children = {}
    for i, group in ipairs(groups) do
        local tests = {}
        for j, spec in ipairs(group.tests) do
            tests[j] = {
                name = spec.name,
                errors = setmetatable({}, {
                    __index = function(_, k)
                        return k == 1 and spec.error or nil
                    end,
                }),
                Status = function()
                    return spec.status, 1
                end,
            }
        end
        children[i] = { name = group.name, children = tests }
    end
    return { children = children, UpdateStatus = function() end }
end

---@param options TestClientOptions?
---@return TestClient
function NewClient(options)
    options = options or {}
    local name = options.name or "DebugLogKeeper"
    local client = { name = name, now = 1797350400, reloads = 0, ns = {}, logged = {} } ---@type TestClient
    local frames = {}

    -- DLAPI as _DebugLog has it: a tab is made by its first line, and its format can only be set
    -- before that.
    client.formats, client.tabFormats = {}, {}
    local tabs = {}
    _G.DLAPI = not options.noDLAPI
            and {
                DebugLog = function(tab, format, ...)
                    tabs[tab] = true
                    client.logged[#client.logged + 1] = tab .. ": " .. format:format(...)
                end,
                RegisterFormat = function(handle, definition)
                    client.formats[handle] = definition
                end,
                IsFormatRegistered = function(handle)
                    return client.formats[handle] ~= nil
                end,
                SetFormat = function(tab, handle)
                    assert(not tabs[tab], "SetFormat after the tab's first line does nothing")
                    client.tabFormats[tab] = handle
                end,
                TimeToString = function(t)
                    return os.date("%m-%d %H:%M:%S", t)
                end,
            }
        or nil
    _G.WoWUnit = options.wowunit and UnitRegistry(options.wowunit)
    _G.hooksecurefunc = function(target, key, hook)
        local original = target[key]
        target[key] = function(...)
            original(...)
            hook(...)
        end
    end

    _G[name .. "DB"] = options.saved
    _G.SlashCmdList = {}
    _G.time = function()
        return client.now
    end
    _G.date = os.date
    -- Forever: a character has a surname, UnitName's second value, and the realm name is empty.
    _G.UnitName = function(unit)
        if unit == "player" then return "Trudy", options.surname end
    end
    _G.GetRealmName = function()
        return options.realm or ""
    end
    _G.Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
    _G.ReloadUI = function()
        client.reloads = client.reloads + 1
    end
    _G.CreateFrame = function()
        local frame = { events = {} }
        function frame:RegisterEvent(event)
            self.events[event] = true
        end
        function frame:SetScript(_, fn)
            self.OnEvent = fn
        end
        frames[#frames + 1] = frame
        return frame
    end

    -- _DebugLog's GUI module, where its window reads the magic button's settings when created.
    client.gui = options.gui or {}
    local debugLog = options.debuglog ~= false
            and {
                debuglog = options.debuglog,
                GetModule = function(_, module, silent)
                    assert(silent, "GetModule without silent errors when the module is missing")
                    return module == "GUI" and not options.noGUI and client.gui or nil
                end,
            }
        or nil
    if options.noLibStub then
        _G.LibStub = nil
    else
        local aceAddon = {}
        function aceAddon:GetAddon(addon, silent)
            assert(silent, "GetAddon without silent errors when the addon is missing")
            return addon == "_DebugLog" and debugLog or nil
        end
        _G.LibStub = function(major, silent)
            assert(silent, "LibStub without silent errors when the library is missing")
            return major == "AceAddon-3.0" and aceAddon or nil
        end
    end

    ---Fires an event at every frame that registered it.
    local function Fire(event)
        for _, frame in ipairs(frames) do
            if frame.events[event] then frame.OnEvent(frame, event) end
        end
    end
    function client:Logout()
        Fire("PLAYER_LOGOUT")
    end
    function client:RunTests()
        _G.WoWUnit:UpdateStatus()
    end
    function client:Saved()
        return _G[name .. "DB"]
    end
    function client:Slash(command)
        for key, fn in pairs(_G.SlashCmdList) do
            local i = 1
            while _G["SLASH_" .. key .. i] do
                if _G["SLASH_" .. key .. i] == command then return fn("") end
                i = i + 1
            end
        end
        error("no slash command " .. command)
    end

    for _, file in ipairs(TOC_FILES) do
        assert(loadfile(file))(name, client.ns)
    end
    Fire("PLAYER_LOGIN")
    return client
end
