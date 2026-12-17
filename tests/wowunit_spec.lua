-- WoWUnit's results in _DebugLog (WoWUnitLog.lua).

-- An error as WoWUnit raises it: the place, two line breaks, the message in white with a line
-- break of its own.
local FAILURE = "Interface/AddOns/Lightsworn/InGame/Tests.lua:12: |n|n|cffffffffExpected 3|nGot 2|r"

---A client with one group's tests.
local function Client(group, tests, options)
    options = options or {}
    options.wowunit = { { name = group, tests = tests } }
    return NewClient(options)
end

describe("WoWUnit results", function()
    it("go to their own tab, one line per test that ran: result, addon, test and error", function()
        local client = Client("Lightsworn", {
            { name = "matrix", status = 2 },
            { name = "tooltip", status = 4, error = FAILURE },
            { name = "flaky", status = 3, error = "Tests.lua:30: boom" },
            { name = "not run", status = 1 },
        })
        client:RunTests()
        assert.are.same({
            "WoWUnit: Passed~Lightsworn~matrix",
            "WoWUnit: Failed~Lightsworn~tooltip: Interface/AddOns/Lightsworn/InGame/Tests.lua:12: Expected 3 Got 2",
            "WoWUnit: Mixed~Lightsworn~flaky: Tests.lua:30: boom",
        }, client.logged)
    end)

    it("log a test again only when its status changes", function()
        local test = { name = "matrix", status = 2 }
        local client = Client("Group", { test })
        client:RunTests()
        client:RunTests()
        test.status, test.error = 4, "x"
        client:RunTests()
        client:RunTests()
        assert.are.same({ "WoWUnit: Passed~Group~matrix", "WoWUnit: Failed~Group~matrix: x" }, client.logged)
    end)

    it("keep a ~ from splitting columns and a | from starting a code", function()
        local client = Client("a~b", { { name = "c|d", status = 4, error = "e ~ f || g" } })
        client:RunTests()
        assert.are.same({ "WoWUnit: Failed~a≈b~c||d: e ≈ f || g" }, client.logged)
    end)

    it("wait for _DebugLog's DLAPI, and need WoWUnit", function()
        local client = Client("G", { { name = "t", status = 2 } }, { noDLAPI = true })
        client:RunTests()
        assert.are.same({}, client.logged)
        assert.has_no.errors(function()
            NewClient():Logout()
        end)
    end)
end)

describe("the WoWUnit tab", function()
    ---A client whose WoWUnit tab holds these lines, as _DebugLog keeps them, and is on show.
    local function Shown(lines)
        local client = Client("G", { { name = "t", status = 2 } })
        client:RunTests() -- sets the tab's format
        local log = {}
        for i, text in ipairs(lines) do
            log[i] = { t = 1797350400 + i, m = text }
        end
        client.gui.display, client.gui.view = {}, "WoWUnit"
        return client, log
    end

    ---The rows the tab's format gives for its lines: per row the text shown in each column.
    local function Rows(lines, filter)
        local client, log = Shown(lines)
        local format = client.formats[client.tabFormats.WoWUnit]
        local source = LibStub("AceAddon-3.0", true):GetAddon("_DebugLog", true)
        source.debuglog = { WoWUnit = log }
        local rows, flex = format.GetSTData("WoWUnit", { "flex", "flex", "drop", "flex", "search" }, filter)
        local shown = {}
        for i, row in ipairs(rows) do
            shown[i] = {}
            for j, cell in ipairs(row.data) do
                shown[i][j] = cell[1]
            end
        end
        return shown, flex
    end

    it("gets a format of its own before its first line: result, addon and message columns", function()
        local client = Client("G", { { name = "t", status = 2 } })
        client:RunTests()
        local format = client.formats[client.tabFormats.WoWUnit]
        assert.are.same({ "ID", "Time", "Result", "Addon", "Message" }, format.colNames)
        assert.are.same({ "flex", "flex", "drop", "flex", "search" }, format.colFlex)
        assert.are.equal(5, #format.colWidth)
        assert.are.equal(5, #format.statusText)
    end)

    it("is registered once", function()
        local client = Client("G", { { name = "t", status = 2 } })
        client:RunTests()
        local format = client.formats[client.tabFormats.WoWUnit]
        client:RunTests()
        assert.are.equal(format, client.formats[client.tabFormats.WoWUnit])
    end)

    it("shows each line in its columns, a failure in red, _DebugLog's own lines as they are", function()
        local rows = Rows({
            "WARN~Log for 'WoWUnit' created",
            "Passed~Lightsworn~matrix",
            "Failed~Lightsworn~tooltip: Expected 3",
            "Mixed~Engage~flaky: boom",
        })
        local time = os.date("%m-%d %H:%M:%S", 1797350400 + 1)
        assert.are.same({ 1, time, "", "", "|cff8888ffLog for 'WoWUnit' created|r" }, rows[1])
        assert.are.same(
            { 2, os.date("%m-%d %H:%M:%S", 1797350402), "Passed", "Lightsworn", "|cffffffffmatrix|r" },
            rows[2]
        )
        assert.are.equal("|cffff8888tooltip: Expected 3|r", rows[3][5])
        assert.are.equal("|cffffff88flaky: boom|r", rows[4][5])
        assert.are.equal("Engage", rows[4][4])
    end)

    it("filters by the result dropdown and by the search box, which looks in every column", function()
        local lines = { "Passed~Lightsworn~matrix", "Failed~Lightsworn~tooltip: x", "Passed~Engage~start" }
        local failed = Rows(lines, { [3] = "Failed" })
        assert.are.equal(1, #failed)
        assert.are.equal("Lightsworn", failed[1][4])
        local engage = Rows(lines, { [5] = "engage" })
        assert.are.equal(1, #engage)
        assert.are.equal(3, engage[1][1])
        assert.are.equal(3, #Rows(lines, { [3] = "", [5] = "" }))
    end)

    it("gives nothing while the tab is not on show, and no rows for a tab with no lines", function()
        local client = Shown({})
        local format = client.formats[client.tabFormats.WoWUnit]
        client.gui.view = "Other"
        assert.is_nil(format.GetSTData("WoWUnit", {}))
        client.gui.view = "WoWUnit"
        local rows, flex = format.GetSTData("WoWUnit", { "drop" })
        assert.are.same({}, rows)
        assert.are.same({ "drop" }, flex)
    end)
end)
