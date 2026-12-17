-- The Save button in _DebugLog's window (SaveButton.lua): the window's own magic button, which
-- the window sets up from three fields on _DebugLog's GUI module when it is created.

describe("the Save button", function()
    it("is the window's magic button, and a click reloads like /dlsave", function()
        local client = NewClient()
        local gui = client.gui
        assert.are.equal("Save", gui.debugLog_defaultMagicButtonText)
        assert.are.equal("Save the log to disk (reloads the interface)", gui.debugLog_defaultMagicButtonStatusText)
        gui.debugLog_defaultMagicButtonCB({}, "LeftButton")
        assert.are.equal(1, client.reloads)
    end)

    it("leaves a magic button another addon set alone", function()
        local theirs = function() end
        local client = NewClient({ gui = { debugLog_defaultMagicButtonCB = theirs } })
        assert.are.equal(theirs, client.gui.debugLog_defaultMagicButtonCB)
        assert.is_nil(client.gui.debugLog_defaultMagicButtonText)
    end)

    it("is left out without _DebugLog's GUI module or without LibStub", function()
        assert.has_no.errors(function()
            NewClient({ noGUI = true })
            NewClient({ debuglog = false })
            NewClient({ noLibStub = true })
        end)
    end)
end)
