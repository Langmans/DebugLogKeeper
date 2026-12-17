---@meta
-- Types for the addon and the part of _DebugLog it reads. Not in the .toc.

---@class Addon
---@field NAME string the folder name
---@field SLASH_ALIAS string
---@field MAX_LINES number
---@field MAX_SESSIONS number
---@field Plain fun(text: string): string a log line without the client's escape sequences
---@field Source fun(): AddonDebugLog? _DebugLog's AceAddon object
---@field GUI fun(): AddonDebugLogGUI? _DebugLog's GUI module
---@field Save fun() reloads, which writes the log to disk

---_DebugLog's AceAddon object, as far as it is read here.
---@class AddonDebugLog
---@field debuglog? table<string, AddonDebugLogEntry[]> tab name -> its lines, this session only
---@field GetModule fun(self: AddonDebugLog, name: string, silent: boolean): table?

---_DebugLog's GUI module: its window sets up the magic button from these when created.
---@class AddonDebugLogGUI
---@field debugLog_defaultMagicButtonText? string
---@field debugLog_defaultMagicButtonStatusText? string
---@field debugLog_defaultMagicButtonCB? fun(button: table, mouseButton: string)
---@field display? table the window, while it is open
---@field view? string the tab on show

---A line in _DebugLog's log: when, and the text as the logging addon formatted it.
---@class AddonDebugLogEntry
---@field t number
---@field m string

---One kept session.
---@class AddonSession
---@field from string login time, "YYYY-MM-DD HH:MM:SS"
---@field to string logout or reload time
---@field character string "Name-Realm"
---@field tabs table<string, string[]> _DebugLog's tab name -> "HH:MM:SS text" lines

---A WoWUnit test, as far as it is read here.
---@class AddonUnitTest
---@field name string
---@field errors string[] newest first
---@field Status fun(self: AddonUnitTest): number, number 1 Idle, 2 Passed, 3 Mixed, 4 Failed

---@class AddonUnitGroup
---@field name string
---@field children AddonUnitTest[]

---WoWUnit's frame, as far as it is read here.
---@class AddonWoWUnit
---@field children AddonUnitGroup[]
---@field UpdateStatus fun(self: AddonWoWUnit)

---@type AddonWoWUnit?
WoWUnit = nil

---_DebugLog's API.
---@class AddonDLAPI
---@field DebugLog fun(tab: string, format: string, ...: any)
---@field RegisterFormat fun(handle: string, definition: table)
---@field IsFormatRegistered fun(handle: string): boolean
---@field SetFormat fun(tab: string, handle: string) only before the tab's first line
---@field TimeToString fun(t: number): string

---@type AddonDLAPI?
DLAPI = nil

---Forever's name constants; the language server's stubs lack them.
---@class Constants
---@field CharacterNameSeparatorConsts {CHARACTERNAME_SURNAME_SEPARATOR: string}?

---The saved variables.
---@class AddonDB
---@field sessions? AddonSession[] newest first
