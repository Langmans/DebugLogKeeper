---@meta
-- Types for the addon and the part of _DebugLog it reads. Not in the .toc.

---@class Addon
---@field NAME string the folder name
---@field SLASH_ALIAS string
---@field MAX_LINES number
---@field MAX_SESSIONS number

---_DebugLog's AceAddon object, as far as it is read here.
---@class AddonDebugLog
---@field debuglog? table<string, AddonDebugLogEntry[]> tab name -> its lines, this session only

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

---The saved variables.
---@class AddonDB
---@field sessions? AddonSession[] newest first
