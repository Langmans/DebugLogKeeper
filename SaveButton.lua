-- A Save button in _DebugLog's window, doing what /dlsave does. It is the window's own magic button
-- (left of Close, which _DebugLog leaves unused): the window reads its text, click and status text
-- from three fields on _DebugLog's GUI module when it is created. Should _DebugLog rename them, the
-- button just does not show.

local _, ns = ... ---@type string, Addon
local Addon = ns

local source = Addon.Source()
---@type AddonDebugLogGUI?
local gui = source and source:GetModule("GUI", true)
if gui and not gui.debugLog_defaultMagicButtonCB then
    gui.debugLog_defaultMagicButtonText = "Save"
    gui.debugLog_defaultMagicButtonStatusText = "Save the log to disk (reloads the interface)"
    gui.debugLog_defaultMagicButtonCB = Addon.Save
end
