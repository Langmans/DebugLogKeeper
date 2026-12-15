-- A simulated client: _DebugLog as LibStub's AceAddon-3.0 hands it out (only its debuglog table,
-- tab name -> { { t = time, m = text } }), the event frame, the clock, the player and the slash
-- commands. NewClient() resets the globals, loads the .toc's files and logs in.

---@class TestClientOptions
---@field name? string the addon's folder name, default "DebugLogKeeper"
---@field debuglog? table<string, { t: number, m: string }[]>|false _DebugLog's log; false: that addon is not there
---@field noLibStub? boolean no LibStub at all
---@field saved? table the saved variables as the last logout left them

---@class TestClient
---@field ns table the addon's namespace
---@field name string
---@field now number the clock time() returns; move it forward to let time pass
---@field reloads number how often ReloadUI ran
---@field Logout fun(self: TestClient) fires PLAYER_LOGOUT
---@field Saved fun(self: TestClient): table? the addon's saved variables
---@field Slash fun(self: TestClient, command: string) runs a slash command as typed

---@param options TestClientOptions?
---@return TestClient
function NewClient(options)
    options = options or {}
    local name = options.name or "DebugLogKeeper"
    local client = { name = name, now = 1797350400, reloads = 0, ns = {} } ---@type TestClient
    local frames = {}

    _G[name .. "DB"] = options.saved
    _G.SlashCmdList = {}
    _G.time = function()
        return client.now
    end
    _G.date = os.date
    _G.UnitName = function(unit)
        return unit == "player" and "Trudy" or nil
    end
    _G.GetRealmName = function()
        return "Ps"
    end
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

    local debugLog = options.debuglog ~= false and { debuglog = options.debuglog } or nil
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

    function client:Logout()
        for _, frame in ipairs(frames) do
            if frame.events.PLAYER_LOGOUT then frame.OnEvent(frame, "PLAYER_LOGOUT") end
        end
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
    return client
end
