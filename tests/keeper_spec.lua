-- Keeping _DebugLog's log at logout (DebugLogKeeper.lua).

local START = 1797350400 -- the client's clock at login, see tests/wow.lua

---A log line as _DebugLog keeps it, seconds after login.
local function entry(seconds, text)
    return { t = START + seconds, m = text }
end

---The time of day of START plus seconds, as the kept lines show it.
local function clock(seconds)
    return os.date("%H:%M:%S", START + seconds)
end

describe("keeping the log", function()
    it("saves each tab's lines with their time at logout", function()
        local client = NewClient({
            debuglog = {
                Tab = { entry(0, "start~first"), entry(65, "second") },
                Other = { entry(5, "one") },
            },
        })
        client.now = START + 600
        client:Logout()
        local session = client:Saved().sessions[1]
        assert.are.same({ clock(0) .. " start~first", clock(65) .. " second" }, session.tabs.Tab)
        assert.are.same({ clock(5) .. " one" }, session.tabs.Other)
        assert.are.equal(os.date("%Y-%m-%d %H:%M:%S", START), session.from)
        assert.are.equal(os.date("%Y-%m-%d %H:%M:%S", START + 600), session.to)
    end)

    it("names the character as the client does: with its surname, and its realm where there is one", function()
        local function character(options)
            options.debuglog = { Tab = { entry(0, "x") } }
            local client = NewClient(options)
            client:Logout()
            return client:Saved().sessions[1].character
        end
        assert.are.equal("Trudy Ps", character({ surname = "Ps" })) -- Forever: no realm
        assert.are.equal("Trudy", character({ surname = "" }))
        assert.are.equal("Trudy", character({}))
        assert.are.equal("Trudy-Camelot", character({ realm = "Camelot" }))
    end)

    it("strips colours, textures and links, and keeps an escaped bar as one", function()
        local client = NewClient({
            debuglog = {
                Tab = {
                    entry(0, "|cFF33FF99green|r and |cnGREEN_FONT_COLOR:named|r"),
                    entry(1, "|TInterface\\Icons\\X:16|t icon |A:atlas:16:16|a atlas"),
                    entry(2, "|Hitem:2512::|h[Rough Arrow]|h a || b|nnext"),
                },
            },
        })
        client:Logout()
        assert.are.same({
            clock(0) .. " green and named",
            clock(1) .. "  icon  atlas",
            clock(2) .. " [Rough Arrow] a | b next",
        }, client:Saved().sessions[1].tabs.Tab)
    end)

    it("keeps only the newest lines of a long tab and says how many it dropped", function()
        local lines = {}
        for i = 1, 2003 do
            lines[i] = entry(0, "line " .. i)
        end
        local client = NewClient({ debuglog = { Tab = lines } })
        client:Logout()
        local kept = client:Saved().sessions[1].tabs.Tab
        assert.are.equal(client.ns.MAX_LINES + 1, #kept)
        assert.are.equal("(3 older lines dropped)", kept[1])
        assert.are.equal(clock(0) .. " line 4", kept[2])
        assert.are.equal(clock(0) .. " line 2003", kept[#kept])
    end)

    it("puts the newest session first and keeps only the last few", function()
        local saved
        for i = 1, 7 do
            local client = NewClient({ saved = saved, debuglog = { Tab = { entry(0, "session " .. i) } } })
            client:Logout()
            saved = client:Saved()
        end
        assert.are.equal(NewClient().ns.MAX_SESSIONS, #saved.sessions)
        assert.are.same({ clock(0) .. " session 7" }, saved.sessions[1].tabs.Tab)
        assert.are.same({ clock(0) .. " session 3" }, saved.sessions[5].tabs.Tab)
    end)

    it("leaves the saved sessions alone when there is nothing to keep", function()
        local earlier = { sessions = { { tabs = { Tab = { "old" } } } } }
        for _, options in ipairs({
            { saved = earlier }, -- _DebugLog logged nothing
            { saved = earlier, debuglog = {} },
            { saved = earlier, debuglog = { Tab = {} } },
            { saved = earlier, debuglog = false }, -- _DebugLog is not there
            { saved = earlier, noLibStub = true },
        }) do
            local client = NewClient(options)
            client:Logout()
            assert.are.equal(earlier, client:Saved())
            assert.are.equal(1, #earlier.sessions)
        end
        local client = NewClient()
        client:Logout()
        assert.is_nil(client:Saved())
    end)
end)

describe("/dlsave", function()
    it("reloads, which writes the log out", function()
        local client = NewClient()
        client:Slash("/dlsave")
        client:Slash("/debuglogkeeper")
        assert.are.equal(2, client.reloads)
    end)
end)
