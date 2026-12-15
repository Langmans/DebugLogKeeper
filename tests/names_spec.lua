-- Every name the game sees comes from the folder name, so a rename is the folder and the .toc.

describe("names", function()
    it("come from the folder name", function()
        local client = NewClient({ name = "Tester", debuglog = { Tab = { { t = 0, m = "x" } } } })
        client:Logout()
        assert.is_table(_G.TesterDB)
        client:Slash("/tester")
        assert.are.equal(1, client.reloads)
        _G.TesterDB = nil
    end)

    it("match the .toc's saved variables", function()
        assert.are.equal(NewClient().ns.Global("DB"), TOC_METADATA.SavedVariables)
    end)
end)
