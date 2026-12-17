-- WoWUnit's results in _DebugLog (WoWUnitLog.lua).

-- An error as WoWUnit raises it: the place, two line breaks, the message in white with a line
-- break of its own.
local FAILURE = "Interface/AddOns/Lightsworn/InGame/Tests.lua:12: |n|n|cffffffffExpected 3|nGot 2|r"

describe("WoWUnit results", function()
    -- _DebugLog takes each "word~" in front as a flag and shows the last one that is not WARN or a
    -- number as the category: the group goes there, the test's name stays in the message.
    it("go to their own tab, one line per test that ran, a failure with its error", function()
        local client = NewClient({
            wowunit = {
                {
                    name = "Lightsworn",
                    tests = {
                        { name = "matrix", status = 2 },
                        { name = "tooltip", status = 4, error = FAILURE },
                        { name = "flaky", status = 3, error = "Tests.lua:30: boom" },
                        { name = "not run", status = 1 },
                    },
                },
            },
        })
        client:RunTests()
        assert.are.same({
            "WoWUnit: Lightsworn~matrix: Passed",
            "WoWUnit: WARN~Lightsworn~tooltip: Failed: Interface/AddOns/Lightsworn/InGame/Tests.lua:12: Expected 3 Got 2",
            "WoWUnit: WARN~Lightsworn~flaky: Mixed: Tests.lua:30: boom",
        }, client.logged)
    end)

    it("log a test again only when its status changes", function()
        local test = { name = "matrix", status = 2 }
        local client = NewClient({ wowunit = { { name = "Group", tests = { test } } } })
        client:RunTests()
        client:RunTests()
        test.status, test.error = 4, "x"
        client:RunTests()
        client:RunTests()
        assert.are.same({ "WoWUnit: Group~matrix: Passed", "WoWUnit: WARN~Group~matrix: Failed: x" }, client.logged)
    end)

    it("keep a ~ from splitting columns and a | from starting a code", function()
        local client = NewClient({
            wowunit = { { name = "a~b", tests = { { name = "c|d", status = 4, error = "e ~ f || g" } } } },
        })
        client:RunTests()
        assert.are.same({ "WoWUnit: WARN~a≈b~c||d: Failed: e ≈ f || g" }, client.logged)
    end)

    it("wait for _DebugLog's DLAPI, and need WoWUnit", function()
        local client =
            NewClient({ noDLAPI = true, wowunit = { { name = "G", tests = { { name = "t", status = 2 } } } } })
        client:RunTests()
        assert.are.same({}, client.logged)
        assert.has_no.errors(function()
            NewClient():Logout()
        end)
    end)
end)
